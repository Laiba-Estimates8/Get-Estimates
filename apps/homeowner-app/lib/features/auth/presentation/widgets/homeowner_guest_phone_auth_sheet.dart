import 'dart:async' show Timer, unawaited;

import 'package:app/core/auth/homeowner_auth_gate.dart';
import 'package:app/core/auth/homeowner_otp_auth_flow.dart';
import 'package:app/core/auth/otp_auth_resolution.dart';
import 'package:app/core/auth/otp_auth_resolution_messages.dart';
import 'package:app/core/auth/phone_auth_error_messages.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/data/repositories/authentication_repository.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/auth/presentation/config/otp_channel_entry_options.dart';
import 'package:app/features/auth/presentation/widgets/pakistan_phone_formatter.dart';
import 'package:app/presentation/widgets/app_message_popup.dart';
import 'package:app/presentation/widgets/legal_dialog.dart';
import 'package:app/presentation/widgets/phone_verification_status_dialog.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum HomeownerGuestAuthSheetStep { phone, otp, profile }

class HomeownerGuestPhoneAuthSheet extends StatefulWidget {
  static const int defaultInitialResendSeconds = 60;

  const HomeownerGuestPhoneAuthSheet({
    super.key,
    required this.hostContext,
    required this.title,
    required this.message,
    this.initialStep = HomeownerGuestAuthSheetStep.phone,
    this.initialPhoneNumber,
    this.initialVerificationId,
    this.initialSessionId,
    this.initialChannel = 'phone',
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
    String initialChannel = 'phone',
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

class _HomeownerGuestPhoneAuthSheetState
    extends State<HomeownerGuestPhoneAuthSheet>
    with WidgetsBindingObserver {
  static const String _kInitialVerificationMessage =
      'Please wait while we confirm this app installation. '
      'A secure verification window may open if Google needs an extra check.';
  static const String _kExternalVerificationMessage =
      'Complete the secure verification window, then return here. '
      'We will continue automatically as soon as Google responds.';
  static const String _kReturnedVerificationMessage =
      'Welcome back. We are still waiting for Google to finish the secure app check.';
  static const int _otpLength = 6;
  static const int _initialResendSeconds = 60;

  final AuthenticationRepository _authRepository =
      AuthenticationRepository.instance;
  final HomeownerAuthSessionUseCase _session =
      HomeownerAuthSessionUseCase.instance;
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();
  final PakistanPhoneFormatter _phoneFormatter = PakistanPhoneFormatter();
  final PhoneVerificationDialogController _verificationDialog =
      PhoneVerificationDialogController();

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
      _startResendTimer(widget.initialCooldownSeconds);
    }
    _otpController.addListener(_onOtpChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _resendTimer?.cancel();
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

  Future<void> _showVerifyingDialog() {
    return _verificationDialog.showVerifying(
      context,
      title: 'Checking your app...',
      message: _kInitialVerificationMessage,
    );
  }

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
      setState(() => _otpError = '');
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
    await LocalStorageService.instance.clearPendingPhoneAuth();
  }

  Future<void> _handleExistingAccountSuccess(
    OtpAuthResolution resolution,
  ) async {
    await _clearGuestAuthState();
    await _session.markResolverAuthenticated();
    if (!mounted) return;
    unawaited(FirestoreImagePrecache.warmGalleryForSignedInUser());
    await _verificationDialog.showSuccess(
      context,
      message:
          resolution.status == OtpAuthResolutionStatus.legacyMigrationCompleted
          ? 'We found your existing account and signed you in.'
          : 'Your sign-in was successful.',
    );
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    Navigator.of(context).pop(true);
    if (!widget.hostContext.mounted) return;
    await HomeownerAuthGate.completeAuthAndResume(widget.hostContext);
  }

  Future<void> _handleProfileCreationSuccess() async {
    await _clearGuestAuthState();
    await _session.markResolverAuthenticated();
    if (!mounted) return;
    unawaited(FirestoreImagePrecache.warmGalleryForSignedInUser());
    await _verificationDialog.showSuccess(
      context,
      message: 'Your account has been created successfully.',
    );
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    Navigator.of(context).pop(true);
    if (!widget.hostContext.mounted) return;
    await HomeownerAuthGate.completeAuthAndResume(widget.hostContext);
  }

  Future<void> _handleSigninResolution(OtpAuthResolution resolution) async {
    appDebugLog(
      '[PhoneAuth][guest_auth_sheet] signin resolution '
      'status=${resolution.status.name} '
      'uid=${resolution.uid ?? "null"} '
      'message=${resolution.message ?? "null"}',
    );
    switch (resolution.status) {
      case OtpAuthResolutionStatus.signinSuccess:
      case OtpAuthResolutionStatus.legacyMigrationCompleted:
      case OtpAuthResolutionStatus.signupCreated:
        await _handleExistingAccountSuccess(resolution);
        return;
      case OtpAuthResolutionStatus.signinNoAccount:
        await LocalStorageService.instance.clearPendingPhoneAuth();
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
    await LocalStorageService.instance.savePendingPhoneAuth(
      phoneNumber: phoneNumber,
      flow: HomeownerOtpAuthFlow.signin.value,
      fullName: '',
      city: '',
      allowProfileCompletion: true,
    );
    try {
      if (preferredChannel == 'phone') {
        await LocalStorageService.instance.updatePendingPhoneAuthHybridState(
          channel: 'phone',
          sessionId: '',
          cooldownSeconds: 180,
          resendAttempt: 3,
          phoneFallbackUnlocked: true,
        );
        await _startPhoneFallbackFlow(
          phoneNumber: phoneNumber,
          cooldownSeconds: 180,
          resendAttempt: 3,
        );
        return;
      }

      final result = await _authRepository.requestHybridOtp(
        phoneNumber: phoneNumber,
        flow: HomeownerOtpAuthFlow.signin.value,
        requestedRole: 'homeowner',
        displayName: '',
        preferredChannel: preferredChannel,
      );
      if (result.channel == 'whatsapp') {
        await LocalStorageService.instance.updatePendingPhoneAuthHybridState(
          channel: 'whatsapp',
          sessionId: result.sessionId,
          cooldownSeconds: result.cooldownSeconds,
          resendAttempt: result.resendAttempt,
          phoneFallbackUnlocked: false,
          verificationId: '',
        );
        if (!mounted) return;
        _startResendTimer(result.cooldownSeconds);
        setState(() {
          _verificationId = null;
          _sessionId = result.sessionId;
          _otpChannel = 'whatsapp';
          _phoneFallbackUnlocked = false;
          _step = HomeownerGuestAuthSheetStep.otp;
          _isLoading = false;
          _otpError = '';
        });
        await _verificationDialog.showSuccess(context, message: result.message);
        if (!mounted) return;
        await _focusOtpField();
        return;
      }

      await LocalStorageService.instance.updatePendingPhoneAuthHybridState(
        channel: 'phone',
        sessionId: '',
        cooldownSeconds: result.cooldownSeconds,
        resendAttempt: result.resendAttempt,
        phoneFallbackUnlocked: true,
      );
      await _startPhoneFallbackFlow(
        phoneNumber: phoneNumber,
        cooldownSeconds: result.cooldownSeconds,
        resendAttempt: result.resendAttempt,
      );
    } catch (error, stackTrace) {
      if (error is FirebaseAuthException) {
        logPhoneAuthException(
          'guest_auth_sheet.verifyPhoneNumber(outerCatch)',
          error,
          stackTrace: stackTrace,
        );
      }
      await _clearGuestAuthState();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _phoneError = error is FirebaseAuthException
            ? friendlyPhoneAuthVerificationMessage(error)
            : 'Could not start verification. Please try again.';
      });
      await _showVerificationFailure(
        error: error is FirebaseAuthException ? error : null,
      );
    }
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

    setState(() {
      _isLoading = true;
      _otpError = '';
    });

    try {
      appDebugLog(
        '[PhoneAuth][guest_auth_sheet.verifyOtp] submitting '
        'phone=${_phoneNumber.isEmpty ? "empty" : "${_phoneNumber.substring(0, 4)}***"} '
        'channel=$_otpChannel '
        'verificationIdLen=${verificationId?.length ?? 0} '
        'sessionIdLen=${sessionId?.length ?? 0} '
        'otpLen=${_otpController.text.length}',
      );
      if (_otpChannel == 'whatsapp') {
        final result = await _authRepository.verifyHybridOtp(
          sessionId: sessionId!,
          otp: _otpController.text,
        );
        await _authRepository.signInWithCustomToken(result.customToken);
      } else {
        final credential = _authRepository.createPhoneCredential(
          verificationId: verificationId!,
          smsCode: _otpController.text,
        );
        await _authRepository.signInWithPhoneCredential(credential);
      }
      final resolution = await _authRepository.finalizeOtpAuth(
        OtpAuthFinalizeRequest(
          flow: HomeownerOtpAuthFlow.signin,
          phoneE164: _phoneNumber,
          allowProfileCompletion: true,
        ),
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      await _handleSigninResolution(resolution);
    } on FirebaseAuthException catch (error, stackTrace) {
      logPhoneAuthException(
        'guest_auth_sheet.verifyOtp',
        error,
        stackTrace: stackTrace,
      );
      await _session.clearResolverAuthenticated();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _otpError = friendlyPhoneOtpSubmitMessage(error);
      });
      await _focusOtpField(clearFirst: true);
    } on FirebaseFunctionsException catch (error, stackTrace) {
      appDebugLog(
        '[PhoneAuth][guest_auth_sheet.verifyOtp] callable failure '
        'code=${error.code} message=${error.message ?? "null"} details=${error.details}',
      );
      appDebugStack(
        label: '[PhoneAuth][guest_auth_sheet.verifyOtp] callable failure',
        stackTrace: stackTrace,
        maxFrames: 12,
      );
      await _session.clearResolverAuthenticated();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _otpError = error.message?.trim().isNotEmpty == true
            ? error.message!.trim()
            : 'Account resolution failed after OTP verification.';
      });
      await _focusOtpField(clearFirst: false);
    } catch (error, stackTrace) {
      appDebugLog(
        '[PhoneAuth][guest_auth_sheet.verifyOtp] unexpected error '
        'type=${error.runtimeType} error=$error',
      );
      appDebugStack(
        label: '[PhoneAuth][guest_auth_sheet.verifyOtp] unexpected error',
        stackTrace: stackTrace,
        maxFrames: 12,
      );
      await _session.clearResolverAuthenticated();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _otpError = _friendlyNonFirebaseError(error);
      });
    }
  }

  Future<void> _resendOtp() async {
    if (_phoneNumber.isEmpty || _isLoading) return;
    _otpController.clear();
    setState(() {
      _isLoading = true;
      _otpError = '';
    });
    await LocalStorageService.instance.savePendingPhoneAuth(
      phoneNumber: _phoneNumber,
      flow: HomeownerOtpAuthFlow.signin.value,
      fullName: '',
      city: '',
      allowProfileCompletion: true,
    );
    try {
      if (_otpChannel == 'whatsapp' && !_phoneFallbackUnlocked) {
        final result = await _authRepository.requestHybridOtp(
          phoneNumber: _phoneNumber,
          flow: HomeownerOtpAuthFlow.signin.value,
          requestedRole: 'homeowner',
          displayName: '',
        );
        if (result.channel == 'whatsapp') {
          await LocalStorageService.instance.updatePendingPhoneAuthHybridState(
            channel: 'whatsapp',
            sessionId: result.sessionId,
            cooldownSeconds: result.cooldownSeconds,
            resendAttempt: result.resendAttempt,
            phoneFallbackUnlocked: false,
            verificationId: '',
          );
          if (!mounted) return;
          _startResendTimer(result.cooldownSeconds);
          setState(() {
            _verificationId = null;
            _sessionId = result.sessionId;
            _otpChannel = 'whatsapp';
            _phoneFallbackUnlocked = false;
            _isLoading = false;
          });
          await _verificationDialog.showSuccess(
            context,
            message: result.message,
          );
          if (!mounted) return;
          await _focusOtpField(clearFirst: true);
          return;
        }

        await LocalStorageService.instance.updatePendingPhoneAuthHybridState(
          channel: 'phone',
          sessionId: '',
          cooldownSeconds: result.cooldownSeconds,
          resendAttempt: result.resendAttempt,
          phoneFallbackUnlocked: true,
        );
        await _startPhoneFallbackFlow(
          phoneNumber: _phoneNumber,
          cooldownSeconds: result.cooldownSeconds,
          resendAttempt: result.resendAttempt,
        );
        return;
      }

      await _startPhoneFallbackFlow(
        phoneNumber: _phoneNumber,
        cooldownSeconds: 180,
        resendAttempt: 3,
      );
    } catch (error) {
      await _clearGuestAuthState();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _otpError = error is FirebaseAuthException
            ? friendlyPhoneAuthVerificationMessage(error)
            : 'Could not resend the OTP right now.';
      });
    }
  }

  Future<void> _submitProfile() async {
    setState(() {
      _attemptedProfileSubmit = true;
      _profileError = '';
    });
    if (!_canSubmitProfile) return;

    setState(() => _isLoading = true);
    try {
      final resolution = await _authRepository.finalizeOtpAuth(
        OtpAuthFinalizeRequest(
          flow: HomeownerOtpAuthFlow.signup,
          phoneE164: _phoneNumber,
          signupDraft: OtpSignupDraft(
            fullName: _fullNameController.text.trim(),
            city: (_selectedCity ?? '').trim(),
          ),
        ),
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      switch (resolution.status) {
        case OtpAuthResolutionStatus.signupCreated:
        case OtpAuthResolutionStatus.signinSuccess:
        case OtpAuthResolutionStatus.legacyMigrationCompleted:
          await _handleProfileCreationSuccess();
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
          return;
      }
    } on FirebaseFunctionsException catch (error, stackTrace) {
      appDebugLog(
        '[PhoneAuth][guest_auth_sheet.submitProfile] callable failure '
        'code=${error.code} message=${error.message ?? "null"} details=${error.details}',
      );
      appDebugStack(
        label: '[PhoneAuth][guest_auth_sheet.submitProfile] callable failure',
        stackTrace: stackTrace,
        maxFrames: 12,
      );
      await _authRepository.discardCurrentPhoneAuthSession();
      await _clearGuestAuthState();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _profileError = error.message?.trim().isNotEmpty == true
            ? error.message!.trim()
            : 'Could not create your account.';
      });
    } on FirebaseAuthException catch (error) {
      await _authRepository.discardCurrentPhoneAuthSession();
      await _clearGuestAuthState();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _profileError = error.message ?? 'Could not create your account.';
      });
    } catch (error, stackTrace) {
      appDebugLog(
        '[PhoneAuth][guest_auth_sheet.submitProfile] unexpected error '
        'type=${error.runtimeType} error=$error',
      );
      appDebugStack(
        label: '[PhoneAuth][guest_auth_sheet.submitProfile] unexpected error',
        stackTrace: stackTrace,
        maxFrames: 12,
      );
      await _authRepository.discardCurrentPhoneAuthSession();
      await _clearGuestAuthState();
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _profileError = _friendlyNonFirebaseError(error);
      });
    }
  }

  String _friendlyNonFirebaseError(Object error) {
    if (error is FirebaseFunctionsException) {
      return error.message?.trim().isNotEmpty == true
          ? error.message!.trim()
          : 'Account resolution failed after OTP verification.';
    }
    return error.toString().trim().isNotEmpty
        ? error.toString().trim()
        : 'Verification failed. Please try again.';
  }

  Future<void> _showVerificationFailure({FirebaseAuthException? error}) async {
    if (!mounted) return;
    await _verificationDialog.showFailure(
      context,
      title: 'Verification failed',
      message: error == null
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

  Future<void> _startPhoneFallbackFlow({
    required String phoneNumber,
    required int cooldownSeconds,
    required int resendAttempt,
  }) async {
    if (!mounted) return;
    await _showVerifyingDialog();
    final stopwatch = Stopwatch()..start();
    logVerifyPhoneNumberRequest('guest_auth_sheet_phone_fallback', phoneNumber);
    await _authRepository.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential credential) async {
        logPhoneAuthCallback(
          'guest_auth_sheet.verifyPhoneNumber(verificationCompleted)',
          elapsedMs: stopwatch.elapsedMilliseconds,
        );
        if (!mounted) return;
        try {
          await _authRepository.signInWithPhoneCredential(credential);
          final resolution = await _authRepository.finalizeOtpAuth(
            OtpAuthFinalizeRequest(
              flow: HomeownerOtpAuthFlow.signin,
              phoneE164: phoneNumber,
              allowProfileCompletion: true,
            ),
          );
          if (!mounted) return;
          setState(() => _isLoading = false);
          await _handleSigninResolution(
            OtpAuthResolution(
              status: resolution.status,
              phoneE164: phoneNumber,
              uid: resolution.uid,
              customToken: resolution.customToken,
              message: resolution.message,
            ),
          );
        } catch (error) {
          await _clearGuestAuthState();
          if (!mounted) return;
          setState(() => _isLoading = false);
          await _showVerificationFailure(
            error: error is FirebaseAuthException ? error : null,
          );
        }
      },
      verificationFailed: (FirebaseAuthException error) async {
        if (!mounted) return;
        await _clearGuestAuthState();
        setState(() {
          _isLoading = false;
          _otpError = friendlyPhoneAuthVerificationMessage(error);
        });
        await _showVerificationFailure(error: error);
      },
      codeSent: (String verificationId, int? resendToken) async {
        await LocalStorageService.instance.updatePendingPhoneAuthHybridState(
          channel: 'phone',
          sessionId: '',
          cooldownSeconds: cooldownSeconds,
          resendAttempt: resendAttempt,
          phoneFallbackUnlocked: true,
          verificationId: verificationId,
        );
        if (!mounted) return;
        _startResendTimer(cooldownSeconds);
        setState(() {
          _verificationId = verificationId;
          _sessionId = null;
          _otpChannel = 'phone';
          _phoneFallbackUnlocked = true;
          _step = HomeownerGuestAuthSheetStep.otp;
          _isLoading = false;
        });
        await _verificationDialog.showSuccess(
          context,
          message:
              'WhatsApp attempts are used. A new OTP has been sent to your phone.',
        );
        if (!mounted) return;
        await _focusOtpField(clearFirst: true);
      },
      codeAutoRetrievalTimeout: (_) async {
        if (!mounted) return;
        setState(() => _isLoading = false);
      },
    );
  }

  Future<void> _handleBack() async {
    if (_isLoading) return;
    switch (_step) {
      case HomeownerGuestAuthSheetStep.phone:
        Navigator.of(context).pop(false);
        return;
      case HomeownerGuestAuthSheetStep.otp:
        await _clearGuestAuthState();
        if (!mounted) return;
        _resendTimer?.cancel();
        setState(() {
          _step = HomeownerGuestAuthSheetStep.phone;
          _verificationId = null;
          _sessionId = null;
          _otpChannel = 'phone';
          _phoneFallbackUnlocked = false;
          _otpController.clear();
          _otpError = '';
        });
        return;
      case HomeownerGuestAuthSheetStep.profile:
        return;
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
        if (OtpChannelEntryOptions.showWhatsappButton) ...[
          _buildPrimaryButton(
            label: 'Send WhatsApp OTP',
            isEnabled: _canSendPhone,
            onTap: () => _submitPhone(),
          ),
          const SizedBox(height: 10),
        ],
        if (OtpChannelEntryOptions.showPhoneButton)
          _buildPrimaryButton(
            label: 'Send Phone OTP',
            isEnabled: _canSendPhone,
            onTap: () => _submitPhone(preferredChannel: 'phone'),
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
              return Container(
                width: 46,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurface
                      : const Color(0xFFF8FBF9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: hasError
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
        if (_otpError.isNotEmpty)
          Text(
            _otpError,
            style: const TextStyle(
              color: Color(0xFFD13E3E),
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
        TextButton(
          onPressed: _isLoading || _secondsRemaining > 0 ? null : _resendOtp,
          child: Text(
            _secondsRemaining > 0
                ? '${_otpChannel == 'whatsapp' ? 'Resend on WhatsApp' : 'Resend by phone'} in ${_secondsRemaining}s'
                : (_otpChannel == 'whatsapp'
                      ? 'Resend on WhatsApp'
                      : 'Resend by phone'),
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
        DropdownButtonFormField<String>(
          initialValue: _selectedCity,
          items: _pakistanCities
              .map(
                (city) =>
                    DropdownMenuItem<String>(value: city, child: Text(city)),
              )
              .toList(),
          onChanged: (value) => setState(() => _selectedCity = value),
          decoration: _sheetInputDecoration(
            context: context,
            label: 'City',
            errorText: _cityError,
          ),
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
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ),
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
          if (_isLoading || _step == HomeownerGuestAuthSheetStep.profile) {
            return;
          }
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
