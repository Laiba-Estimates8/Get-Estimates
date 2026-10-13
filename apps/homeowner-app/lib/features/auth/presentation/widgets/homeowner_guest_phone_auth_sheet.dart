import 'dart:async' show StreamSubscription, Timer, unawaited;

import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/support/homeowner_otp_error_messages.dart';
import 'package:app/features/auth/application/use_cases/complete_homeowner_guest_profile_use_case.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/auth/application/use_cases/resend_homeowner_otp_use_case.dart';
import 'package:app/features/auth/application/use_cases/restore_pending_homeowner_auth_use_case.dart';
import 'package:app/features/auth/application/use_cases/start_homeowner_phone_verification_use_case.dart';
import 'package:app/features/auth/application/use_cases/submit_homeowner_otp_verification_use_case.dart';
import 'package:app/features/auth/data/datasources/homeowner_auth_local_data_source.dart';
import 'package:app/features/auth/data/repositories/homeowner_auth_repository_impl.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_failure.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/presentation/cubit/homeowner_guest_profile_completion_cubit.dart';
import 'package:app/features/auth/presentation/cubit/homeowner_otp_verification_cubit.dart';
import 'package:app/features/auth/presentation/cubit/homeowner_phone_entry_cubit.dart';
import 'package:app/features/auth/presentation/config/otp_channel_entry_options.dart';
import 'package:app/features/auth/presentation/support/otp_auth_resolution_messages.dart';
import 'package:app/features/auth/presentation/support/phone_auth_error_messages.dart';
import 'package:app/features/auth/presentation/widgets/pakistan_phone_formatter.dart';
import 'package:app/features/auth/presentation/widgets/phone_verification_status_dialog.dart';
import 'package:app/features/inspiration_gallery/data/support/inspiration_gallery_image_warmup.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/homeowner_dropdown_field.dart';
import 'package:app/shared/widgets/legal_dialog.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum HomeownerGuestAuthSheetStep { phone, otp, profile }

class HomeownerGuestPhoneAuthSheet extends StatefulWidget {
  static const int defaultInitialResendSeconds = 30;

  const HomeownerGuestPhoneAuthSheet({
    super.key,
    required this.hostContext,
    required this.title,
    required this.message,
    this.initialStep = HomeownerGuestAuthSheetStep.phone,
    this.initialPhoneNumber,
    this.initialVerificationId,
    this.initialSessionId,
    this.initialChannel = 'whatsapp',
    this.initialCooldownSeconds = defaultInitialResendSeconds,
    this.initialPhoneFallbackUnlocked = false,
  });

  final BuildContext hostContext;
  final String title;
  final String message;
  final HomeownerGuestAuthSheetStep initialStep;
  final String? initialPhoneNumber;
  final String? initialVerificationId;
  final String? initialSessionId;
  final String initialChannel;
  final int initialCooldownSeconds;
  final bool initialPhoneFallbackUnlocked;

  static Future<bool?> show(
    BuildContext context, {
    required BuildContext hostContext,
    required String title,
    required String message,
    HomeownerGuestAuthSheetStep initialStep = HomeownerGuestAuthSheetStep.phone,
    String? initialPhoneNumber,
    String? initialVerificationId,
    String? initialSessionId,
    String initialChannel = 'whatsapp',
    int initialCooldownSeconds = defaultInitialResendSeconds,
    bool initialPhoneFallbackUnlocked = false,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HomeownerGuestPhoneAuthSheet(
        hostContext: hostContext,
        title: title,
        message: message,
        initialStep: initialStep,
        initialPhoneNumber: initialPhoneNumber,
        initialVerificationId: initialVerificationId,
        initialSessionId: initialSessionId,
        initialChannel: initialChannel,
        initialCooldownSeconds: initialCooldownSeconds,
        initialPhoneFallbackUnlocked: initialPhoneFallbackUnlocked,
      ),
    );
  }

  @override
  State<HomeownerGuestPhoneAuthSheet> createState() =>
      _HomeownerGuestPhoneAuthSheetState();
}

class HomeownerGuestAuthSheetResult {
  const HomeownerGuestAuthSheetResult._({required this.authenticated});

  const HomeownerGuestAuthSheetResult.dismissed()
    : this._(authenticated: false);

  const HomeownerGuestAuthSheetResult.authenticated()
    : this._(authenticated: true);

  final bool authenticated;
}

class _HomeownerGuestPhoneAuthSheetState
    extends State<HomeownerGuestPhoneAuthSheet>
    with WidgetsBindingObserver {
  static const String _kExternalVerificationMessage =
      'Complete the secure verification window, then return here. '
      'We will continue automatically as soon as Google responds.';
  static const String _kReturnedVerificationMessage =
      'Welcome back. We are still waiting for Google to finish the secure app check.';
  static const int _otpLength = 6;
  static const int _initialResendSeconds = 30;

  final HomeownerAuthRepositoryImpl _authRepository =
      HomeownerAuthRepositoryImpl();
  final HomeownerAuthSessionUseCase _session =
      HomeownerAuthSessionUseCase.instance;
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();
  final PakistanPhoneFormatter _phoneFormatter = PakistanPhoneFormatter();
  final PhoneVerificationDialogController _verificationDialog =
      PhoneVerificationDialogController();
  late final HomeownerPhoneEntryCubit _phoneEntryCubit;
  late final HomeownerOtpVerificationCubit _otpCubit;
  late final HomeownerGuestProfileCompletionCubit _profileCubit;
  StreamSubscription<HomeownerPhoneEntryState>? _phoneEntrySubscription;
  StreamSubscription<HomeownerOtpVerificationState>? _otpSubscription;
  StreamSubscription<HomeownerGuestProfileCompletionState>?
  _profileSubscription;

  HomeownerGuestAuthSheetStep _step = HomeownerGuestAuthSheetStep.phone;
  String? _verificationId;
  String? _sessionId;
  String _phoneNumber = '';
  String _otpChannel = 'phone';
  bool _phoneFallbackUnlocked = false;
  String? _selectedCity;
  bool _hasAcceptedTerms = true;
  bool _isLoading = false;
  bool _attemptedProfileSubmit = false;
  String _phoneError = '';
  String _otpError = '';
  bool _otpVerificationSuccessful = false;
  String _profileError = '';
  String _entryPreferredChannel = 'whatsapp';
  int _secondsRemaining = _initialResendSeconds;
  Timer? _resendTimer;

  static const List<String> _pakistanCities = [
    'Lahore',
    'Islamabad',
    'Karachi',
  ];

  String get _rawPhone =>
      _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');

  String get _maskedPhone {
    final digits = _phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 4) return _phoneNumber;
    return '+92 ${digits.substring(digits.length - 10, digits.length - 7)} '
        '${digits.substring(digits.length - 7, digits.length - 4)} '
        '${digits.substring(digits.length - 4)}';
  }

  bool get _canSendPhone =>
      _rawPhone.length == 10 && _hasAcceptedTerms && !_isLoading;

  bool get _canSubmitOtp =>
      _otpController.text.length == _otpLength && !_isLoading;

  bool get _canSubmitProfile =>
      _fullNameController.text.trim().isNotEmpty &&
      (_selectedCity?.trim().isNotEmpty ?? false) &&
      _hasAcceptedTerms &&
      !_isLoading;

  bool _isPhoneActionLoading(String channel) =>
      _isLoading &&
      _step == HomeownerGuestAuthSheetStep.phone &&
      _entryPreferredChannel == channel;

  String? get _nameError {
    if (!_attemptedProfileSubmit) return null;
    if (_fullNameController.text.trim().isEmpty) {
      return 'Please enter your full name.';
    }
    return null;
  }

  String? get _cityError {
    if (!_attemptedProfileSubmit) return null;
    if ((_selectedCity?.trim().isNotEmpty ?? false) == false) {
      return 'Please select your city.';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _phoneEntryCubit = HomeownerPhoneEntryCubit(
      StartHomeownerPhoneVerificationUseCase(_authRepository),
      RestorePendingHomeownerAuthUseCase(),
    );
    _otpCubit = HomeownerOtpVerificationCubit(
      SubmitHomeownerOtpVerificationUseCase(_authRepository),
      ResendHomeownerOtpUseCase(_authRepository),
    );
    _profileCubit = HomeownerGuestProfileCompletionCubit(
      CompleteHomeownerGuestProfileUseCase(_authRepository),
    );
    _phoneEntrySubscription = _phoneEntryCubit.stream.listen(
      _handlePhoneEntryStateChanged,
    );
    _otpSubscription = _otpCubit.stream.listen(_handleOtpStateChanged);
    _profileSubscription = _profileCubit.stream.listen(
      _handleProfileStateChanged,
    );
    _step = widget.initialStep;
    _verificationId = widget.initialVerificationId;
    _sessionId = widget.initialSessionId;
    _phoneNumber = widget.initialPhoneNumber?.trim() ?? '';
    _otpChannel = widget.initialChannel;
    _phoneFallbackUnlocked = widget.initialPhoneFallbackUnlocked;
    if (_phoneNumber.isNotEmpty) {
      final digits = _phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
      final localDigits = digits.startsWith('92') && digits.length >= 12
          ? digits.substring(2)
          : digits;
      _phoneController.text = localDigits.length > 10
          ? localDigits.substring(localDigits.length - 10)
          : localDigits;
    }
    if (_step == HomeownerGuestAuthSheetStep.otp) {
      _otpCubit.initialize(
        channel: _otpChannel,
        cooldownSeconds: widget.initialCooldownSeconds,
        phoneFallbackUnlocked: _phoneFallbackUnlocked,
      );
      _startResendTimer(widget.initialCooldownSeconds);
    }
    _otpController.addListener(_onOtpChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _resendTimer?.cancel();
    unawaited(_phoneEntrySubscription?.cancel());
    unawaited(_otpSubscription?.cancel());
    unawaited(_profileSubscription?.cancel());
    _phoneEntryCubit.close();
    _otpCubit.close();
    _profileCubit.close();
    _phoneController.dispose();
    _otpController.removeListener(_onOtpChanged);
    _otpController.dispose();
    _fullNameController.dispose();
    _otpFocusNode.dispose();
    _verificationDialog.disposeController();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (_verificationDialog.isVerifying) {
      if (state == AppLifecycleState.inactive ||
          state == AppLifecycleState.paused) {
        _verificationDialog.updateVerifyingMessage(
          message: _kExternalVerificationMessage,
        );
      } else if (state == AppLifecycleState.resumed) {
        _verificationDialog.updateVerifyingMessage(
          message: _kReturnedVerificationMessage,
        );
      }
    }
    if (state == AppLifecycleState.resumed &&
        _verificationDialog.needsRestore) {
      unawaited(_verificationDialog.ensureVisible(context));
    }
  }

  void _showLegalDialog(String title) => showLegalDialog(context, title);

  void _onOtpChanged() {
    final raw = _otpController.text;
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits != raw || digits.length > _otpLength) {
      final limited = digits.length > _otpLength
          ? digits.substring(0, _otpLength)
          : digits;
      _otpController.value = TextEditingValue(
        text: limited,
        selection: TextSelection.collapsed(offset: limited.length),
      );
      return;
    }
    if (_otpError.isNotEmpty && mounted) {
      setState(() {
        _otpError = '';
        _otpVerificationSuccessful = false;
      });
    } else if (mounted) {
      setState(() {});
    }
  }

  void _startResendTimer([int? seconds]) {
    _resendTimer?.cancel();
    _secondsRemaining = seconds ?? _initialResendSeconds;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining == 0) {
        timer.cancel();
        return;
      }
      setState(() => _secondsRemaining -= 1);
    });
  }

  Future<void> _focusOtpField({bool clearFirst = false}) async {
    if (!mounted) return;
    if (clearFirst) {
      _otpController.clear();
    }
    await Future<void>.delayed(const Duration(milliseconds: 60));
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FocusScope.of(context).requestFocus(_otpFocusNode);
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    });
  }

  Future<void> _clearGuestAuthState() async {
    await _session.clearResolverAuthenticated();
    await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
  }

  Future<void> _handlePhoneEntryStateChanged(
    HomeownerPhoneEntryState state,
  ) async {
    if (!mounted) return;
    setState(() {
      _isLoading = state.isLoading;
      if (state.status == HomeownerPhoneEntryStatus.failure &&
          (state.message?.trim().isNotEmpty ?? false)) {
        _phoneError = state.message!.trim();
      }
    });

    switch (state.status) {
      case HomeownerPhoneEntryStatus.codeSent:
      case HomeownerPhoneEntryStatus.restoredPending:
        final args = state.navigation?.arguments ?? const <String, Object?>{};
        _otpController.clear();
        _otpCubit.initialize(
          channel: (args['channel'] as String?) ?? 'phone',
          cooldownSeconds: (args['cooldownSeconds'] as int?) ?? 60,
          phoneFallbackUnlocked: args['phoneFallbackUnlocked'] == true,
        );
        _startResendTimer((args['cooldownSeconds'] as int?) ?? 60);
        setState(() {
          _verificationId = args['verificationId'] as String?;
          _sessionId = args['sessionId'] as String?;
          _otpChannel = (args['channel'] as String?) ?? 'phone';
          _phoneFallbackUnlocked = args['phoneFallbackUnlocked'] == true;
          _step = HomeownerGuestAuthSheetStep.otp;
          _phoneError = '';
          _otpError = '';
        });
        if (!mounted) return;
        await _focusOtpField(clearFirst: true);
        _phoneEntryCubit.clearTransientState();
        return;
      case HomeownerPhoneEntryStatus.verified:
        final resolution = state.resolution;
        if (resolution == null) return;
        await _handleSigninResolution(resolution);
        _phoneEntryCubit.clearTransientState();
        return;
      case HomeownerPhoneEntryStatus.failure:
        await _showVerificationFailure(
          failureReason: state.failureReason,
          message: state.message,
        );
        _phoneEntryCubit.clearTransientState();
        return;
      case HomeownerPhoneEntryStatus.idle:
      case HomeownerPhoneEntryStatus.loading:
        return;
    }
  }

  Future<void> _handleOtpStateChanged(
    HomeownerOtpVerificationState state,
  ) async {
    if (!mounted) return;
    setState(() {
      _isLoading = state.isLoading;
      _secondsRemaining = state.secondsRemaining;
      _otpChannel = state.channel;
      _phoneFallbackUnlocked = state.phoneFallbackUnlocked;
      _otpError = state.errorMessage ?? _otpError;
    });

    switch (state.status) {
      case HomeownerOtpVerificationStatus.verified:
        final resolution = state.resolution;
        if (resolution == null) return;
        setState(() {
          _otpVerificationSuccessful = true;
          _otpError = '';
        });
        await Future<void>.delayed(const Duration(milliseconds: 900));
        if (!mounted) return;
        await _handleSigninResolution(resolution);
        _otpCubit.clearTransientState();
        return;
      case HomeownerOtpVerificationStatus.resent:
        final args = state.navigation?.arguments ?? const <String, Object?>{};
        setState(() {
          _verificationId =
              args['verificationId'] as String? ?? _verificationId;
          _sessionId = args['sessionId'] as String? ?? _sessionId;
          _otpChannel = (args['channel'] as String?) ?? _otpChannel;
          _phoneFallbackUnlocked =
              (args['phoneFallbackUnlocked'] as bool?) ??
              _phoneFallbackUnlocked;
          _otpError = '';
        });
        _startResendTimer((args['cooldownSeconds'] as int?) ?? 60);
        await _verificationDialog.showSuccess(
          context,
          message: state.message ?? 'A new OTP has been sent.',
        );
        if (!mounted) return;
        await _focusOtpField(clearFirst: true);
        _otpCubit.clearTransientState();
        return;
      case HomeownerOtpVerificationStatus.failure:
        setState(() {
          _otpVerificationSuccessful = false;
          _otpError = 'Verification Unsuccessful, Try again';
        });
        await _focusOtpField();
        return;
      case HomeownerOtpVerificationStatus.idle:
      case HomeownerOtpVerificationStatus.submitting:
      case HomeownerOtpVerificationStatus.resendInProgress:
        return;
    }
  }

  Future<void> _handleProfileStateChanged(
    HomeownerGuestProfileCompletionState state,
  ) async {
    if (!mounted) return;
    setState(() {
      _isLoading = state.isLoading;
      if (state.status == HomeownerGuestProfileCompletionStatus.failure) {
        _profileError = state.errorMessage ?? 'Could not create your account.';
      }
    });

    switch (state.status) {
      case HomeownerGuestProfileCompletionStatus.success:
        final resolution = state.resolution;
        if (resolution == null) return;
        switch (resolution.status) {
          case OtpAuthResolutionStatus.signupCreated:
          case OtpAuthResolutionStatus.signinSuccess:
          case OtpAuthResolutionStatus.legacyMigrationCompleted:
            await _handleProfileCreationSuccess();
            _profileCubit.clearTransientState();
            return;
          case OtpAuthResolutionStatus.signupPhoneExists:
          case OtpAuthResolutionStatus.signinNoAccount:
          case OtpAuthResolutionStatus.phoneConflict:
          case OtpAuthResolutionStatus.legacyMigrationRequired:
            await _authRepository.discardCurrentPhoneAuthSession();
            await _clearGuestAuthState();
            if (!mounted) return;
            setState(() {
              _profileError = friendlyOtpResolutionMessage(resolution);
            });
            _profileCubit.clearTransientState();
            return;
        }
      case HomeownerGuestProfileCompletionStatus.failure:
        _profileCubit.clearTransientState();
        return;
      case HomeownerGuestProfileCompletionStatus.idle:
      case HomeownerGuestProfileCompletionStatus.submitting:
        return;
    }
  }

  Future<void> _handleExistingAccountSuccess(
    OtpAuthResolution resolution,
  ) async {
    await _clearGuestAuthState();
    await _session.markResolverAuthenticated();
    if (!mounted) return;
    unawaited(warmInspirationGalleryForSignedInUser());
    await _finishSuccessfulAuthCloseAndResume();
  }

  Future<void> _handleProfileCreationSuccess() async {
    await _clearGuestAuthState();
    await _session.markResolverAuthenticated();
    if (!mounted) return;
    unawaited(warmInspirationGalleryForSignedInUser());
    await _finishSuccessfulAuthCloseAndResume();
  }

  Future<void> _finishSuccessfulAuthCloseAndResume() async {
    if (!mounted) return;
    HomeownerLogger.info('auth_guest_sheet_success_close', {
      'feature': 'auth',
      'route': 'guest_phone_auth_sheet',
      'traceId': HomeownerLogger.ensureTraceId('auth'),
      'step': _step.name,
    });
    Navigator.of(
      context,
    ).pop(const HomeownerGuestAuthSheetResult.authenticated());
  }

  Future<void> _handleSigninResolution(OtpAuthResolution resolution) async {
    HomeownerLogger.info('auth_guest_sheet_signin_resolution', {
      'feature': 'auth',
      'route': 'guest_phone_auth_sheet',
      'traceId': HomeownerLogger.ensureTraceId('auth'),
      'status': resolution.status.name,
      'uid': resolution.uid,
      'message': resolution.message,
    });
    switch (resolution.status) {
      case OtpAuthResolutionStatus.signinSuccess:
      case OtpAuthResolutionStatus.legacyMigrationCompleted:
      case OtpAuthResolutionStatus.signupCreated:
        await _handleExistingAccountSuccess(resolution);
        return;
      case OtpAuthResolutionStatus.signinNoAccount:
        await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
        if (!mounted) return;
        setState(() {
          _step = HomeownerGuestAuthSheetStep.profile;
          _isLoading = false;
          _otpError = '';
          _profileError = '';
          _attemptedProfileSubmit = false;
        });
        return;
      case OtpAuthResolutionStatus.signupPhoneExists:
      case OtpAuthResolutionStatus.phoneConflict:
      case OtpAuthResolutionStatus.legacyMigrationRequired:
        await _authRepository.discardCurrentPhoneAuthSession();
        await _clearGuestAuthState();
        if (!mounted) return;
        setState(() => _isLoading = false);
        await AppMessagePopup.show(
          context,
          message: friendlyOtpResolutionMessage(resolution),
          isError: true,
        );
        return;
    }
  }

  Future<void> _submitPhone({String preferredChannel = 'whatsapp'}) async {
    if (!_canSendPhone) return;
    final phoneNumber = '+92$_rawPhone';
    _entryPreferredChannel = preferredChannel;
    setState(() {
      _phoneNumber = phoneNumber;
      _phoneError = '';
      _otpError = '';
      _profileError = '';
      _isLoading = true;
    });
    FocusScope.of(context).unfocus();
    await _clearGuestAuthState();
    await _phoneEntryCubit.sendOtp(
      phoneNumber: phoneNumber,
      flow: HomeownerOtpAuthFlow.signin,
      fullName: '',
      city: '',
      allowProfileCompletion: true,
      preferredChannel: preferredChannel,
    );
  }

  Future<void> _verifyOtp() async {
    if (!_canSubmitOtp) return;
    final verificationId = _verificationId;
    final sessionId = _sessionId;
    if (_otpChannel == 'whatsapp' && (sessionId == null || sessionId.isEmpty)) {
      setState(() => _otpError = 'Session expired. Please resend OTP.');
      return;
    }
    if (_otpChannel != 'whatsapp' &&
        (verificationId == null || verificationId.isEmpty)) {
      setState(() => _otpError = 'Session expired. Please resend OTP.');
      return;
    }

    HomeownerLogger.info('auth_guest_sheet_verify_otp_submit', {
      'feature': 'auth',
      'route': 'guest_phone_auth_sheet',
      'traceId': HomeownerLogger.ensureTraceId('auth'),
      'phone': HomeownerLogger.redactPhone(_phoneNumber),
      'channel': _otpChannel,
      'verificationIdLength': verificationId?.length ?? 0,
      'sessionIdLength': sessionId?.length ?? 0,
      'otpLength': _otpController.text.length,
    });
    await _otpCubit.verifyOtp(
      otp: _otpController.text,
      channel: _otpChannel,
      phoneNumber: _phoneNumber,
      flow: HomeownerOtpAuthFlow.signin,
      fullName: '',
      city: '',
      allowProfileCompletion: true,
      verificationId: verificationId,
      sessionId: sessionId,
    );
  }

  Future<void> _resendOtp() async {
    if (_phoneNumber.isEmpty || _isLoading) return;
    _otpController.clear();
    await _otpCubit.resend(
      phoneNumber: _phoneNumber,
      flow: HomeownerOtpAuthFlow.signin,
      currentChannel: _otpChannel,
      fullName: '',
      city: '',
      allowProfileCompletion: true,
      phoneFallbackUnlocked: _phoneFallbackUnlocked,
    );
  }

  Future<void> _submitProfile() async {
    setState(() {
      _attemptedProfileSubmit = true;
      _profileError = '';
    });
    if (!_canSubmitProfile) return;
    await _profileCubit.submit(
      phoneNumber: _phoneNumber,
      fullName: _fullNameController.text.trim(),
      city: (_selectedCity ?? '').trim(),
    );
  }

  Future<void> _showVerificationFailure({
    HomeownerOtpFailureReason? failureReason,
    String? message,
    Object? error,
  }) async {
    if (!mounted) return;
    await _verificationDialog.showFailure(
      context,
      title: homeownerOtpFailureTitle(failureReason),
      message: failureReason != null
          ? homeownerOtpFailureMessage(failureReason)
          : message?.trim().isNotEmpty == true
          ? message!.trim()
          : error == null
          ? 'We could not verify this app installation. Please try again.'
          : friendlyPhoneAuthVerificationMessage(error),
      onRetry: () async {
        if (_step == HomeownerGuestAuthSheetStep.phone) {
          await _submitPhone(preferredChannel: _entryPreferredChannel);
        } else if (_step == HomeownerGuestAuthSheetStep.otp) {
          await _resendOtp();
        }
      },
    );
  }

  Future<void> _handleBack() async {
    if (_isLoading) return;
    switch (_step) {
      case HomeownerGuestAuthSheetStep.phone:
        Navigator.of(
          context,
        ).pop(const HomeownerGuestAuthSheetResult.dismissed());
        return;
      case HomeownerGuestAuthSheetStep.otp:
        await _clearGuestAuthState();
        if (!mounted) return;
        _resendTimer?.cancel();
        setState(() {
          _step = HomeownerGuestAuthSheetStep.phone;
          _verificationId = null;
          _sessionId = null;
          _otpChannel = 'whatsapp';
          _phoneFallbackUnlocked = false;
          _otpController.clear();
          _otpError = '';
        });
        return;
      case HomeownerGuestAuthSheetStep.profile:
        Navigator.of(
          context,
        ).pop(const HomeownerGuestAuthSheetResult.dismissed());
        unawaited(_discardIncompleteProfileSession());
        return;
    }
  }

  Future<void> _discardIncompleteProfileSession() async {
    try {
      await _authRepository.discardCurrentPhoneAuthSession();
      await _clearGuestAuthState();
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'auth_guest_sheet_incomplete_profile_cleanup_failed',
        {
          'feature': 'auth',
          'route': 'guest_phone_auth_sheet',
          'traceId': HomeownerLogger.ensureTraceId('auth'),
        },
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  InputDecoration _sheetInputDecoration({
    required BuildContext context,
    required String label,
    String? errorText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7);
    final focusedColor = const Color(0xFF4C8F70);
    return InputDecoration(
      labelText: label,
      errorText: errorText,
      filled: true,
      fillColor: isDark ? AppColors.darkSurface : Colors.white,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      labelStyle: TextStyle(
        color: isDark ? AppColors.darkMutedText : const Color(0xFF66707A),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: focusedColor, width: 1.3),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD13E3E)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD13E3E), width: 1.3),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isPhoneStep = _step == HomeownerGuestAuthSheetStep.phone;
    final title = switch (_step) {
      HomeownerGuestAuthSheetStep.phone => widget.title,
      HomeownerGuestAuthSheetStep.otp => 'Verify your OTP',
      HomeownerGuestAuthSheetStep.profile => 'Complete Profile',
    };
    final subtitle = switch (_step) {
      HomeownerGuestAuthSheetStep.phone => widget.message,
      HomeownerGuestAuthSheetStep.otp =>
        _otpChannel == 'whatsapp'
            ? 'Enter the 6-digit code sent on WhatsApp to $_maskedPhone. You will only continue after verification succeeds.'
            : 'Enter the 6-digit code sent to $_maskedPhone. You will only continue after verification succeeds.',
      HomeownerGuestAuthSheetStep.profile =>
        'We verified $_maskedPhone. Add your name and city to finish creating your homeowner account.',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _handleBack,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.white.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  _step == HomeownerGuestAuthSheetStep.phone
                      ? Icons.close_rounded
                      : Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: isDark ? Colors.white : const Color(0xFF1F2937),
                ),
              ),
            ),
            const Spacer(),
            Container(
              width: 42,
              height: 5,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : const Color(0xFFC6D8D0),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const Spacer(),
            const SizedBox(width: 36),
          ],
        ),
        SizedBox(height: isPhoneStep ? 8 : 12),
        Row(
          children: [
            Container(
              width: isPhoneStep ? 42 : 46,
              height: isPhoneStep ? 42 : 46,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                ),
                borderRadius: BorderRadius.circular(isPhoneStep ? 14 : 16),
              ),
              child: Icon(
                Icons.verified_user_rounded,
                color: Colors.white,
                size: isPhoneStep ? 20 : 21,
              ),
            ),
            SizedBox(width: isPhoneStep ? 10 : 12),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: isPhoneStep ? 22 : 23,
                  color: isDark ? AppColors.darkText : const Color(0xFF252233),
                ),
              ),
            ),
          ],
        ),
        if (!isPhoneStep) ...[
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF5B6472),
              height: 1.3,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPhoneStep(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          inputFormatters: <TextInputFormatter>[_phoneFormatter],
          onChanged: (_) {
            if (_phoneError.isNotEmpty) {
              setState(() => _phoneError = '');
            } else {
              setState(() {});
            }
          },
          decoration: _sheetInputDecoration(
            context: context,
            label: 'Phone number',
            errorText: _phoneError.isEmpty ? null : _phoneError,
            prefixIcon: Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, end: 10),
              child: Center(
                widthFactor: 1,
                child: Text(
                  '+92',
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF252233),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
        //commented for future use
        // const SizedBox(height: 14),
        // Container(
        //   padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        //   decoration: BoxDecoration(
        //     color: isDark
        //         ? Colors.white.withValues(alpha: 0.05)
        //         : const Color(0xFFF7FAF8),
        //     borderRadius: BorderRadius.circular(14),
        //     border: Border.all(
        //       color: isDark
        //           ? Colors.white.withValues(alpha: 0.08)
        //           : const Color(0xFFE2E8E4),
        //     ),
        //   ),
        //   child: Text(
        //     'Guests can browse freely. OTP is only required when you want to save, chat, post, or use account features.',
        //     style: TextStyle(
        //       color: isDark ? AppColors.darkMutedText : const Color(0xFF66707A),
        //       fontWeight: FontWeight.w500,
        //       height: 1.35,
        //     ),
        //   ),
        // ),
        const SizedBox(height: 12),
        _buildTermsRow(context, compact: true),
        const SizedBox(height: 14),
        if (OtpChannelEntryOptions.showPhoneButton)
          _buildPrimaryButton(
            label: 'Send code by SMS',
            isEnabled: _canSendPhone,
            onTap: () => _submitPhone(preferredChannel: 'phone'),
            isLoading: _isPhoneActionLoading('phone'),
            icon: const Icon(Icons.sms_outlined, color: Colors.white),
          ),
        if (OtpChannelEntryOptions.showPhoneButton &&
            OtpChannelEntryOptions.showWhatsappButton)
          const SizedBox(height: 12),
        if (OtpChannelEntryOptions.showWhatsappButton)
          _buildPrimaryButton(
            label: 'Send code by WhatsApp',
            isEnabled: _canSendPhone,
            onTap: () => _submitPhone(),
            isLoading: _isPhoneActionLoading('whatsapp'),
            icon: _buildWhatsappIcon(),
          ),
      ],
    );
  }

  Widget _buildOtpStep(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: () {
            unawaited(_focusOtpField());
          },
          behavior: HitTestBehavior.opaque,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(_otpLength, (index) {
              final otp = _otpController.text;
              final char = index < otp.length ? otp[index] : '';
              final filled = char.isNotEmpty;
              final hasError = _otpError.isNotEmpty;
              final showCaret =
                  _otpFocusNode.hasFocus && index == otp.length && !filled;
              return AnimatedContainer(
                duration: Duration(milliseconds: 180 + (index * 90)),
                curve: Curves.easeOutCubic,
                width: 46,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurface
                      : const Color(0xFFF8FBF9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _otpVerificationSuccessful
                        ? const Color(0xFF22A06B)
                        : hasError
                        ? const Color(0xFFD13E3E)
                        : filled
                        ? const Color(0xFF4C8F70)
                        : (isDark
                              ? AppColors.darkBorder
                              : const Color(0xFFD7D7D7)),
                  ),
                ),
                child: char.isNotEmpty
                    ? Text(
                        char,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkText
                              : const Color(0xFF252233),
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                        ),
                      )
                    : showCaret
                    ? Container(
                        width: 2,
                        height: 20,
                        color: const Color(0xFF4C8F70),
                      )
                    : null,
              );
            }),
          ),
        ),
        SizedBox(
          width: 0,
          height: 0,
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: _otpController,
              focusNode: _otpFocusNode,
              autofocus: false,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              enableInteractiveSelection: false,
              decoration: const InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_otpVerificationSuccessful || _otpError.isNotEmpty)
          Text(
            _otpVerificationSuccessful
                ? 'Verification Successful'
                : 'Verification Unsuccessful, Try again',
            style: TextStyle(
              color: _otpVerificationSuccessful
                  ? const Color(0xFF1D8B5C)
                  : const Color(0xFFD13E3E),
              fontWeight: FontWeight.w500,
            ),
          ),

        // commented for future use
        // const SizedBox(height: 10),
        // Container(
        //   padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        //   decoration: BoxDecoration(
        //     color: isDark
        //         ? Colors.white.withValues(alpha: 0.05)
        //         : const Color(0xFFF7FAF8),
        //     borderRadius: BorderRadius.circular(14),
        //     border: Border.all(
        //       color: isDark
        //           ? Colors.white.withValues(alpha: 0.08)
        //           : const Color(0xFFE2E8E4),
        //     ),
        //   ),
        //   child: Text(
        //     'If Google opens a secure verification window during resend, complete it and return here. We will keep your place.',
        //     style: TextStyle(
        //       color: isDark ? AppColors.darkMutedText : const Color(0xFF66707A),
        //       fontWeight: FontWeight.w500,
        //       height: 1.35,
        //     ),
        //   ),
        // ),
        const SizedBox(height: 16),
        _buildPrimaryButton(
          label: 'Verify OTP',
          isEnabled: _canSubmitOtp,
          onTap: _verifyOtp,
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _isLoading || _secondsRemaining > 0 ? null : _resendOtp,
            icon: _otpChannel == 'phone'
                ? const Icon(Icons.sms_outlined, size: 18)
                : _buildWhatsappIcon(
                    size: 18,
                    color: _isLoading || _secondsRemaining > 0
                        ? Theme.of(context).disabledColor
                        : const Color(0xFF2F7C5C),
                  ),
            label: Text(
              _secondsRemaining > 0
                  ? 'Resend OTP in ${_secondsRemaining}s'
                  : 'Resend OTP',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _fullNameController,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() {}),
          decoration: _sheetInputDecoration(
            context: context,
            label: 'Full name',
            errorText: _nameError,
          ),
        ),
        const SizedBox(height: 14),
        HomeownerDropdownField<String>(
          initialValue: _selectedCity,
          hintText: 'Select city',
          items: _pakistanCities
              .map(
                (city) =>
                    DropdownMenuItem<String>(value: city, child: Text(city)),
              )
              .toList(),
          onChanged: (value) => setState(() => _selectedCity = value),
          errorText: _cityError,
        ),
        if (_profileError.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            _profileError,
            style: const TextStyle(
              color: Color(0xFFD13E3E),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        const SizedBox(height: 16),
        _buildTermsRow(context),
        const SizedBox(height: 20),
        _buildPrimaryButton(
          label: 'Create account',
          isEnabled: _canSubmitProfile,
          onTap: _submitProfile,
        ),
      ],
    );
  }

  Widget _buildTermsRow(BuildContext context, {bool compact = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: _hasAcceptedTerms,
          activeColor: const Color(0xFF4C8F70),
          materialTapTargetSize: compact
              ? MaterialTapTargetSize.shrinkWrap
              : MaterialTapTargetSize.padded,
          visualDensity: compact
              ? VisualDensity.compact
              : VisualDensity.standard,
          onChanged: (value) {
            setState(() => _hasAcceptedTerms = value ?? false);
          },
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: compact ? 7 : 10),
            child: Text.rich(
              TextSpan(
                style: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF5B6472),
                  height: compact ? 1.25 : 1.35,
                  fontSize: compact ? 12.5 : null,
                ),
                children: [
                  const TextSpan(text: 'By continuing, you agree to our '),
                  TextSpan(
                    text: 'Terms Conditions',
                    style: const TextStyle(color: Color(0xFF2F7C5C)),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => _showLegalDialog('Terms Conditions'),
                  ),
                  const TextSpan(text: ' and '),
                  TextSpan(
                    text: 'Privacy Policy.',
                    style: const TextStyle(color: Color(0xFF2F7C5C)),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => _showLegalDialog('Privacy Policy'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required bool isEnabled,
    required VoidCallback onTap,
    bool isLoading = false,
    Widget? icon,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: isEnabled
              ? const [Color(0xFF4C8F70), Color(0xFF3A7057)]
              : const [Color(0xFFB6C2BD), Color(0xFFA9B7B1)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isEnabled ? onTap : null,
          child: SizedBox(
            height: 52,
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (icon != null) ...[
                              icon,
                              const SizedBox(width: 8),
                            ],
                            Text(
                              label,
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWhatsappIcon({double size = 20, Color color = Colors.white}) {
    return SvgPicture.asset(
      'assets/images/whatsapp_otp.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          if (_isLoading) return;
          await _handleBack();
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkBackground : const Color(0xFFF0F5F3),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                _step == HomeownerGuestAuthSheetStep.phone ? 12 : 14,
                20,
                20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  SizedBox(
                    height: _step == HomeownerGuestAuthSheetStep.phone
                        ? 12
                        : 14,
                  ),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(
                      16,
                      _step == HomeownerGuestAuthSheetStep.phone ? 12 : 16,
                      16,
                      _step == HomeownerGuestAuthSheetStep.phone ? 14 : 18,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : const Color(0xFFD7D7D7),
                      ),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: switch (_step) {
                        HomeownerGuestAuthSheetStep.phone => _buildPhoneStep(
                          context,
                        ),
                        HomeownerGuestAuthSheetStep.otp => _buildOtpStep(
                          context,
                        ),
                        HomeownerGuestAuthSheetStep.profile =>
                          _buildProfileStep(context),
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
