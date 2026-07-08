import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/models/sign_up_flow.dart';
import 'package:app/features/auth/application/use_cases/resend_homeowner_otp_use_case.dart';
import 'package:app/features/auth/application/use_cases/submit_homeowner_otp_verification_use_case.dart';
import 'package:app/features/auth/data/datasources/homeowner_auth_local_data_source.dart';
import 'package:app/features/auth/data/repositories/homeowner_auth_repository_impl.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/presentation/cubit/homeowner_otp_verification_cubit.dart';
import 'package:app/features/auth/presentation/navigation/homeowner_auth_gate.dart';
import 'package:app/features/auth/presentation/support/otp_auth_resolution_messages.dart';
import 'package:app/features/auth/presentation/support/phone_auth_error_messages.dart';
import 'package:app/features/auth/presentation/widgets/homeowner_guest_phone_auth_sheet.dart';
import 'package:app/features/auth/presentation/widgets/homeowner_guest_profile_completion_sheet.dart';
import 'package:app/features/auth/presentation/widgets/phone_verification_status_dialog.dart';
import 'package:app/features/inspiration_gallery/data/support/inspiration_gallery_image_warmup.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LoginSignupPageFiveOtpVerification extends StatefulWidget {
  const LoginSignupPageFiveOtpVerification({super.key});

  @override
  State<LoginSignupPageFiveOtpVerification> createState() =>
      _LoginSignupPageFiveOtpVerificationState();
}

class _LoginSignupPageFiveOtpVerificationState
    extends State<LoginSignupPageFiveOtpVerification>
    with WidgetsBindingObserver {
  static const String _kInitialVerificationMessage =
      'Please wait while we confirm this app installation. '
      'A secure verification window may open if Google needs an extra check.';
  static const String _kExternalVerificationMessage =
      'Complete the secure verification window, then return here. '
      'We will send the next OTP as soon as Google responds.';
  static const String _kReturnedVerificationMessage =
      'Welcome back. We are still waiting for Google to finish the secure app check.';

  final HomeownerAuthRepositoryImpl _authRepository =
      HomeownerAuthRepositoryImpl();
  final PhoneVerificationDialogController _verificationDialog =
      PhoneVerificationDialogController();
  late final HomeownerOtpVerificationCubit _otpCubit;
  StreamSubscription<HomeownerOtpVerificationState>? _otpSubscription;
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _otpLength = 6;
  static const _initialResendSeconds = 60;
  static const _kVerificationSuccessDelay = Duration(milliseconds: 1200);

  final _otpController = TextEditingController();
  final _otpFocusNode = FocusNode();

  int _secondsRemaining = _initialResendSeconds;
  Timer? _resendTimer;
  bool _isLoading = false;
  String _errorMessage = '';

  String? _verificationId;
  String? _sessionId;
  String _phoneNumber = '';
  HomeownerOtpAuthFlow _flow = HomeownerOtpAuthFlow.signup;
  String _otpChannel = 'phone';
  bool _phoneFallbackUnlocked = false;
  bool _routeArgsRead = false;
  String _routeFullName = '';
  String _routeCity = '';
  bool _allowProfileCompletion = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _otpCubit = HomeownerOtpVerificationCubit(
      SubmitHomeownerOtpVerificationUseCase(_authRepository),
      ResendHomeownerOtpUseCase(_authRepository),
    );
    _otpSubscription = _otpCubit.stream.listen(_handleOtpStateChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeArgsRead) return;
    _routeArgsRead = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map) {
      _verificationId = args['verificationId'] as String?;
      _sessionId = args['sessionId'] as String?;
      _phoneNumber = (args['phoneNumber'] as String?) ?? '';
      _flow = parseHomeownerOtpAuthFlow(args['flow'] as String?);
      _allowProfileCompletion = args['allowProfileCompletion'] == true;
      _otpChannel = (args['channel'] as String? ?? 'phone').trim();
      _phoneFallbackUnlocked = args['phoneFallbackUnlocked'] == true;
      final fn = args['fullName'];
      if (fn is String) {
        _routeFullName = fn.trim();
      }
      final city = args['city'];
      if (city is String) {
        _routeCity = city.trim();
      }
      _secondsRemaining =
          (args['cooldownSeconds'] as int?) ?? _initialResendSeconds;
    } else {
      final pending = HomeownerAuthLocalDataSource.instance
          .getPendingPhoneAuth();
      if ((pending?.hasVerificationId ?? false) ||
          (pending?.sessionId?.isNotEmpty ?? false)) {
        _verificationId = pending!.verificationId;
        _sessionId = pending.sessionId;
        _phoneNumber = pending.phoneNumber;
        _flow = parseHomeownerOtpAuthFlow(pending.flow);
        _routeFullName = pending.fullName.trim();
        _routeCity = pending.city.trim();
        _allowProfileCompletion = pending.allowProfileCompletion;
        _otpChannel = pending.channel;
        _phoneFallbackUnlocked = pending.phoneFallbackUnlocked;
        _secondsRemaining = pending.cooldownSeconds;
      }
    }
    if (_routeFullName.isNotEmpty) {
      SignUpFlow.instance.setFullName(_routeFullName);
    }
    if (_routeCity.isNotEmpty) {
      SignUpFlow.instance.setCity(_routeCity);
    }
    _otpCubit.initialize(
      channel: _otpChannel,
      cooldownSeconds: _secondsRemaining,
      phoneFallbackUnlocked: _phoneFallbackUnlocked,
    );
    _startResendTimer();
    _otpController.addListener(_onOtpTextChanged);
    _otpFocusNode.addListener(_onOtpFocusChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_otpSubscription?.cancel());
    _otpCubit.close();
    _resendTimer?.cancel();
    _otpController.removeListener(_onOtpTextChanged);
    _otpFocusNode.removeListener(_onOtpFocusChanged);
    _otpController.dispose();
    _otpFocusNode.dispose();
    _verificationDialog.disposeController();
    super.dispose();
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
      _errorMessage = state.errorMessage ?? '';
    });
    switch (state.status) {
      case HomeownerOtpVerificationStatus.verified:
        final resolution = state.resolution;
        if (resolution == null) return;
        await _handleVerifiedResolution(resolution);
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
        });
        await _showVerificationSuccess(
          message: state.message ?? 'A new OTP has been sent.',
        );
        _startResendTimer(
          (args['cooldownSeconds'] as int?) ?? state.secondsRemaining,
        );
        _otpCubit.clearTransientState();
        return;
      case HomeownerOtpVerificationStatus.failure:
        _clearOtp();
        _otpCubit.clearTransientState();
        return;
      case HomeownerOtpVerificationStatus.idle:
      case HomeownerOtpVerificationStatus.submitting:
      case HomeownerOtpVerificationStatus.resendInProgress:
        return;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (_verificationDialog.isVerifying) {
      if (state == AppLifecycleState.inactive ||
          state == AppLifecycleState.paused) {
        HomeownerLogger.info('auth_otp_verification_backgrounded', {
          'feature': 'auth',
          'route': 'login_signup_five',
          'traceId': HomeownerLogger.ensureTraceId('auth'),
          'lifecycleState': state.name,
        });
        _verificationDialog.updateVerifyingMessage(
          message: _kExternalVerificationMessage,
        );
      } else if (state == AppLifecycleState.resumed) {
        HomeownerLogger.info('auth_otp_verification_resumed', {
          'feature': 'auth',
          'route': 'login_signup_five',
          'traceId': HomeownerLogger.ensureTraceId('auth'),
          'lifecycleState': state.name,
        });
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

  Future<void> _showVerifyingDialog() {
    return _verificationDialog.showVerifying(
      context,
      title: 'Checking your app…',
      message: _kInitialVerificationMessage,
    );
  }

  String _resolvedSignupFullName() {
    if (_routeFullName.isNotEmpty) return _routeFullName;
    return SignUpFlow.instance.fullName?.trim() ?? '';
  }

  String _resolvedSignupCity() {
    if (_routeCity.isNotEmpty) return _routeCity;
    return SignUpFlow.instance.city?.trim() ?? '';
  }

  void _startResendTimer([int? seconds]) {
    _resendTimer?.cancel();
    setState(() => _secondsRemaining = seconds ?? _initialResendSeconds);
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

  void _onOtpTextChanged() {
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
    if (_errorMessage.isNotEmpty) {
      setState(() => _errorMessage = '');
    }
  }

  void _onOtpFocusChanged() {
    if (mounted) setState(() {});
  }

  void _clearOtp() {
    _otpController.clear();
    if (!_otpFocusNode.hasFocus) {
      _otpFocusNode.requestFocus();
    }
  }

  OtpAuthFinalizeRequest _buildFinalizeRequest() {
    final fullName = _resolvedSignupFullName();
    final city = _resolvedSignupCity();
    return OtpAuthFinalizeRequest(
      flow: _flow,
      phoneE164: _phoneNumber,
      signupDraft: _flow == HomeownerOtpAuthFlow.signup
          ? OtpSignupDraft(fullName: fullName, city: city)
          : null,
      allowProfileCompletion:
          _flow == HomeownerOtpAuthFlow.signin && _allowProfileCompletion,
    );
  }

  Future<void> _handleSuccessfulResolution(OtpAuthResolution resolution) async {
    await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
    await HomeownerAuthLocalDataSource.instance.setIsLoggedIn(true);
    if (!mounted) return;
    unawaited(warmInspirationGalleryForSignedInUser());
    final successMessage =
        resolution.status == OtpAuthResolutionStatus.legacyMigrationCompleted
        ? 'We found your existing account and signed you in.'
        : (_flow == HomeownerOtpAuthFlow.signup
              ? 'Your account has been created successfully.'
              : 'Your sign-in was successful.');
    await _showVerificationSuccess(message: successMessage);
    if (!mounted) return;
    await HomeownerAuthGate.completeAuthAndResume(context);
  }

  Future<void> _handleSignupPhoneExists(OtpAuthResolution resolution) async {
    await AppMessagePopup.show(
      context,
      message: friendlyOtpResolutionMessage(resolution),
      isError: true,
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      AppRouter.loginSignupSixSignIn,
      arguments: {'phoneNumber': _phoneNumber},
    );
  }

  Future<void> _handleSigninNoAccount(OtpAuthResolution resolution) async {
    if (!_allowProfileCompletion) {
      await AppMessagePopup.show(
        context,
        message: friendlyOtpResolutionMessage(resolution),
        isError: true,
      );
      if (!mounted) return;
      SignUpFlow.instance.setPhone(_phoneNumber);
      Navigator.of(context).pushReplacementNamed(
        AppRouter.loginSignupThreeSignUpForm,
        arguments: {'phoneNumber': _phoneNumber},
      );
      return;
    }

    await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
    if (!mounted) return;
    final draft = await HomeownerGuestProfileCompletionSheet.show(
      context,
      phoneNumber: _phoneNumber,
    );
    if (draft == null) {
      await _authRepository.discardCurrentPhoneAuthSession();
      await HomeownerAuthLocalDataSource.instance.setIsLoggedIn(false);
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(AppRouter.homeOwnerInterface, (route) => false);
      return;
    }

    final signupResolution = await _authRepository.finalizeOtpAuth(
      OtpAuthFinalizeRequest(
        flow: HomeownerOtpAuthFlow.signup,
        phoneE164: _phoneNumber,
        signupDraft: draft,
      ),
    );
    if (!mounted) return;
    switch (signupResolution.status) {
      case OtpAuthResolutionStatus.signupCreated:
      case OtpAuthResolutionStatus.signinSuccess:
      case OtpAuthResolutionStatus.legacyMigrationCompleted:
        await _handleSuccessfulResolution(signupResolution);
        return;
      case OtpAuthResolutionStatus.signupPhoneExists:
      case OtpAuthResolutionStatus.signinNoAccount:
      case OtpAuthResolutionStatus.phoneConflict:
      case OtpAuthResolutionStatus.legacyMigrationRequired:
        await _authRepository.discardCurrentPhoneAuthSession();
        await HomeownerAuthLocalDataSource.instance.setIsLoggedIn(false);
        if (!mounted) return;
        await AppMessagePopup.show(
          context,
          message: friendlyOtpResolutionMessage(signupResolution),
          isError: true,
        );
        return;
    }
  }

  Future<void> _finalizeVerifiedPhoneSession() async {
    HomeownerLogger.info('auth_otp_finalize_request', {
      'feature': 'auth',
      'route': 'login_signup_five',
      'traceId': HomeownerLogger.ensureTraceId('auth'),
      'flow': _flow.value,
      'phone': HomeownerLogger.redactPhone(_phoneNumber),
      'allowProfileCompletion': _allowProfileCompletion,
    });
    final resolution = await _authRepository.finalizeOtpAuth(
      _buildFinalizeRequest(),
    );
    if (!mounted) return;
    switch (resolution.status) {
      case OtpAuthResolutionStatus.signupCreated:
      case OtpAuthResolutionStatus.signinSuccess:
      case OtpAuthResolutionStatus.legacyMigrationCompleted:
        await _handleSuccessfulResolution(resolution);
        return;
      case OtpAuthResolutionStatus.signupPhoneExists:
        await _handleSignupPhoneExists(resolution);
        return;
      case OtpAuthResolutionStatus.signinNoAccount:
        await _handleSigninNoAccount(resolution);
        return;
      case OtpAuthResolutionStatus.phoneConflict:
      case OtpAuthResolutionStatus.legacyMigrationRequired:
        throw Exception(friendlyOtpResolutionMessage(resolution));
    }
  }

  Future<void> _handleVerifiedResolution(OtpAuthResolution resolution) async {
    switch (resolution.status) {
      case OtpAuthResolutionStatus.signupCreated:
      case OtpAuthResolutionStatus.signinSuccess:
      case OtpAuthResolutionStatus.legacyMigrationCompleted:
        await _handleSuccessfulResolution(resolution);
        return;
      case OtpAuthResolutionStatus.signupPhoneExists:
        await _handleSignupPhoneExists(resolution);
        return;
      case OtpAuthResolutionStatus.signinNoAccount:
        await _handleSigninNoAccount(resolution);
        return;
      case OtpAuthResolutionStatus.phoneConflict:
      case OtpAuthResolutionStatus.legacyMigrationRequired:
        throw Exception(friendlyOtpResolutionMessage(resolution));
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpChannel == 'whatsapp' &&
        (_sessionId == null || _sessionId!.isEmpty)) {
      setState(
        () => _errorMessage = 'Session expired. Please go back and resend.',
      );
      return;
    }
    if (_otpChannel != 'whatsapp' &&
        (_verificationId == null || _verificationId!.isEmpty)) {
      setState(
        () => _errorMessage = 'Session expired. Please go back and resend.',
      );
      return;
    }

    final otp = _otpController.text;
    if (otp.length != _otpLength) return;
    await _otpCubit.verifyOtp(
      otp: otp,
      channel: _otpChannel,
      phoneNumber: _phoneNumber,
      flow: _flow,
      fullName: _resolvedSignupFullName(),
      city: _resolvedSignupCity(),
      allowProfileCompletion: _allowProfileCompletion,
      verificationId: _verificationId,
      sessionId: _sessionId,
    );
  }

  Future<void> _resendOtpViaCubit() async {
    final phone = _phoneNumber.isNotEmpty ? _phoneNumber : '';
    if (phone.isEmpty) return;

    _clearOtp();
    await _otpCubit.resend(
      phoneNumber: phone,
      flow: _flow,
      fullName: _resolvedSignupFullName(),
      city: _resolvedSignupCity(),
      allowProfileCompletion: _allowProfileCompletion,
      phoneFallbackUnlocked: _phoneFallbackUnlocked,
      currentChannel: _otpChannel,
    );
  }

  // ignore: unused_element
  Future<void> _startPhoneFallbackResend({
    required String phone,
    required int cooldownSeconds,
    required int resendAttempt,
  }) async {
    if (!mounted) return;
    await _showVerifyingDialog();
    final stopwatch = Stopwatch()..start();
    logVerifyPhoneNumberRequest(
      'login_signup_five_resend_phone_fallback',
      phone,
    );
    logPhoneAuthAttemptContext(
      phase: 'login_signup_five_resend_phone_fallback',
      phoneNumber: phone,
      flow: _flow.value,
      currentUser: _authRepository.currentUser,
    );
    await _authRepository.verifyPhoneNumber(
      phoneNumber: phone,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) async {
        logPhoneAuthCallback(
          'resend.verifyPhoneNumber(verificationCompleted)',
          elapsedMs: stopwatch.elapsedMilliseconds,
        );
        if (!mounted) return;
        try {
          await _authRepository.signInWithPhoneCredential(credential);
          await _finalizeVerifiedPhoneSession();
          if (!mounted) return;
          setState(() => _isLoading = false);
        } catch (e, st) {
          if (!mounted) return;
          if (isFirebaseAuthException(e)) {
            logPhoneAuthException(
              'resend.verifyPhoneNumber(verificationCompleted)',
              e,
              stackTrace: st,
            );
          } else if (isFirebaseFunctionsException(e)) {
            logPhoneAuthFunctionsException(
              'resend.verifyPhoneNumber(verificationCompleted)',
              e,
              stackTrace: st,
            );
          } else {
            logPhoneAuthUnexpectedError(
              'resend.verifyPhoneNumber(verificationCompleted)',
              e,
              stackTrace: st,
            );
          }
          setState(() => _isLoading = false);
          await _showVerificationFailure(error: e);
        }
      },
      verificationFailed: (e) async {
        logPhoneAuthCallback(
          'resend.verifyPhoneNumber(verificationFailed)',
          elapsedMs: stopwatch.elapsedMilliseconds,
        );
        final errorDetails = PhoneAuthErrorDetails.from(e);
        if (errorDetails.code == 'missing-recaptcha-token') {
          HomeownerLogger.warning('auth_otp_resend_missing_recaptcha_token', {
            'feature': 'auth',
            'route': 'login_signup_five',
            'traceId': HomeownerLogger.ensureTraceId('auth'),
            'flow': _flow.value,
            'debugMode': kDebugMode,
            'currentUserPresent': _authRepository.currentUser != null,
          });
        }
        if (!mounted) return;
        await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
        logPhoneAuthException(
          'resend.verifyPhoneNumber(verificationFailed)',
          e,
          stackTrace: StackTrace.current,
        );
        setState(() => _isLoading = false);
        await _showVerificationFailure(error: e);
      },
      codeSent: (String verificationId, int? resendToken) async {
        await HomeownerAuthLocalDataSource.instance
            .updatePendingPhoneAuthHybridState(
              channel: 'phone',
              sessionId: '',
              cooldownSeconds: cooldownSeconds,
              resendAttempt: resendAttempt,
              phoneFallbackUnlocked: true,
              verificationId: verificationId,
            );
        logPhoneAuthCallback(
          'resend.verifyPhoneNumber(codeSent)',
          elapsedMs: stopwatch.elapsedMilliseconds,
          verificationId: verificationId,
          resendToken: resendToken,
        );
        if (!mounted) return;
        setState(() {
          _verificationId = verificationId;
          _sessionId = null;
          _otpChannel = 'phone';
          _phoneFallbackUnlocked = true;
          _isLoading = false;
        });
        await _showVerificationSuccess(
          message:
              'WhatsApp attempts are used. A new OTP has been sent to your phone.',
        );
        if (!mounted) return;
        _startResendTimer(cooldownSeconds);
      },
      codeAutoRetrievalTimeout: (_) async {
        logPhoneAuthCallback(
          'resend.verifyPhoneNumber(codeAutoRetrievalTimeout)',
          elapsedMs: stopwatch.elapsedMilliseconds,
        );
        if (!mounted) return;
        setState(() => _isLoading = false);
        if (_verificationDialog.state == PhoneVerificationUiState.verifying) {
          await _showVerificationFailure();
        }
      },
    );
  }

  // ignore: unused_element
  Future<void> _resendOtp() async {
    final phone = _phoneNumber.isNotEmpty ? _phoneNumber : '';
    if (phone.isEmpty) return;

    _clearOtp();
    setState(() {
      _errorMessage = '';
      _isLoading = true;
    });
    await HomeownerAuthLocalDataSource.instance.savePendingPhoneAuth(
      phoneNumber: phone,
      flow: _flow.value,
      fullName: _resolvedSignupFullName(),
      city: _resolvedSignupCity(),
      allowProfileCompletion: _allowProfileCompletion,
    );
    try {
      if (_otpChannel == 'whatsapp' && !_phoneFallbackUnlocked) {
        final result = await _authRepository.requestHybridOtp(
          phoneNumber: phone,
          flow: _flow.value,
          requestedRole: 'homeowner',
          displayName: _resolvedSignupFullName(),
        );
        if (result.channel == 'whatsapp') {
          await HomeownerAuthLocalDataSource.instance
              .updatePendingPhoneAuthHybridState(
                channel: 'whatsapp',
                sessionId: result.sessionId,
                cooldownSeconds: result.cooldownSeconds,
                resendAttempt: result.resendAttempt,
                phoneFallbackUnlocked: false,
                verificationId: '',
              );
          if (!mounted) return;
          setState(() {
            _verificationId = null;
            _sessionId = result.sessionId;
            _otpChannel = 'whatsapp';
            _phoneFallbackUnlocked = false;
            _isLoading = false;
          });
          await _showVerificationSuccess(message: result.message);
          if (!mounted) return;
          _startResendTimer(result.cooldownSeconds);
          return;
        }

        await HomeownerAuthLocalDataSource.instance
            .updatePendingPhoneAuthHybridState(
              channel: 'phone',
              sessionId: '',
              cooldownSeconds: result.cooldownSeconds,
              resendAttempt: result.resendAttempt,
              phoneFallbackUnlocked: true,
            );
        await _startPhoneFallbackResend(
          phone: phone,
          cooldownSeconds: result.cooldownSeconds,
          resendAttempt: result.resendAttempt,
        );
        return;
      }

      await _startPhoneFallbackResend(
        phone: phone,
        cooldownSeconds: 180,
        resendAttempt: 3,
      );
    } catch (e, st) {
      if (!mounted) return;
      await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
      if (isFirebaseFunctionsException(e)) {
        logPhoneAuthFunctionsException(
          'resend.verifyPhoneNumber(outerCatch)',
          e,
          stackTrace: st,
        );
      } else {
        logPhoneAuthUnexpectedError(
          'resend.verifyPhoneNumber(outerCatch)',
          e,
          stackTrace: st,
        );
      }
      setState(() => _isLoading = false);
      await _showVerificationFailure(
        error: isFirebaseAuthException(e) ? e : null,
      );
    }
  }

  Future<void> _showVerificationSuccess({required String message}) async {
    if (!mounted) return;
    await _verificationDialog.showSuccess(context, message: message);
    await Future<void>.delayed(_kVerificationSuccessDelay);
  }

  Future<void> _showVerificationFailure({Object? error}) async {
    if (!mounted) return;
    final isRateLimited =
        error != null &&
        PhoneAuthErrorDetails.from(error).code == 'too-many-requests';
    await _verificationDialog.showFailure(
      context,
      title: isRateLimited ? 'Too many requests' : 'Verification failed',
      message: error == null
          ? 'We could not verify this app installation. Please try again or use an officially distributed build.'
          : friendlyPhoneAuthVerificationMessage(error),
      onRetry: isRateLimited
          ? null
          : () async {
              if (!mounted) return;
              HomeownerLogger.info('auth_otp_failure_retry_requested', {
                'feature': 'auth',
                'route': 'login_signup_five',
                'traceId': HomeownerLogger.ensureTraceId('auth'),
              });
              await _resendOtpViaCubit();
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_allowProfileCompletion) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: HomeownerGuestPhoneAuthSheet(
            hostContext: context,
            title: 'Verify your OTP',
            message: _otpChannel == 'whatsapp'
                ? 'Enter the 6-digit code sent on WhatsApp to continue securely.'
                : 'Enter the 6-digit code sent to your phone to continue securely.',
            initialStep: HomeownerGuestAuthSheetStep.otp,
            initialPhoneNumber: _phoneNumber,
            initialVerificationId: _verificationId,
            initialSessionId: _sessionId,
            initialChannel: _otpChannel,
            initialCooldownSeconds: _secondsRemaining,
            initialPhoneFallbackUnlocked: _phoneFallbackUnlocked,
          ),
        ),
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSigninFlow = _flow == HomeownerOtpAuthFlow.signin;
    final maskedPhone = _phoneNumber.length > 5
        ? '${_phoneNumber.substring(0, _phoneNumber.length - 4)}****'
        : _phoneNumber;

    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      resizeToAvoidBottomInset: false,
      statusBarForegroundColor: Colors.white,
      backgroundColor: isDark
          ? AppColors.darkBackground
          : const Color(0xFFF0F5F3),
      builder: (context, data) {
        final useTabletPhotoFit = data.width >= 700;
        final isTabletLandscape = useTabletPhotoFit && data.width > data.height;
        final bottomSafeInset = data.bottomOffset;
        final contentWidth = homeOwnerConstrainedContentWidth(
          data,
          phoneWidthFactor: 0.88,
          tabletWidthFactor: 0.5,
          minWidth: 300.0,
          maxWidth: 460.0,
        );
        final horizontalInset = (data.width - contentWidth) / 2;
        final otpBoxSize = data.sr(48).clamp(40.0, 54.0);
        final buttonHeight = data.sy(44).clamp(38.0, 44.0);
        const buttonBottomGap = 10.0;
        final contentTopInset = data.sy(34).clamp(24.0, 44.0);
        final confirmBottom = bottomSafeInset + buttonBottomGap;

        return ListenableBuilder(
          listenable: _otpController,
          builder: (context, _) {
            final otp = _otpController.text;
            final canConfirm = otp.length == _otpLength && !_isLoading;

            return GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SizedBox.expand(
                child: Stack(
                  children: [
                    if (useTabletPhotoFit)
                      Positioned.fill(
                        child: Image.asset(
                          'assets/images/ls_page_4_bg.png',
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                        ),
                      )
                    else
                      const Positioned.fill(
                        child: ColoredBox(color: Color(0xFFF0F5F3)),
                      ),
                    Positioned.fill(
                      child: Image.asset(
                        useTabletPhotoFit
                            ? 'assets/images/ls_page_1_overlay.png'
                            : 'assets/images/ls_page_4_bg.png',
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                      ),
                    ),
                    if (useTabletPhotoFit)
                      Positioned(
                        top:
                            data.topOffset +
                            (isTabletLandscape ? data.sy(10) : data.sy(20)),
                        bottom: isTabletLandscape
                            ? data.height * 0.34
                            : data.height * 0.38,
                        left:
                            (data.width -
                                (isTabletLandscape
                                    ? (data.width * 0.34).clamp(240.0, 320.0)
                                    : (data.width * 0.48).clamp(
                                        260.0,
                                        360.0,
                                      ))) /
                            2,
                        child: IgnorePointer(
                          child: SizedBox(
                            width: isTabletLandscape
                                ? (data.width * 0.34).clamp(240.0, 320.0)
                                : (data.width * 0.48).clamp(260.0, 360.0),
                            // child: Image.asset(
                            //   'assets/images/young_logo_bg.png',
                            //   fit: BoxFit.contain,
                            //   alignment: Alignment.topCenter,
                            // ),
                          ),
                        ),
                      ),
                    if (isDark)
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: ColoredBox(color: Color(0x42000000)),
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalInset,
                        data.sy(12) + contentTopInset,
                        horizontalInset,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Close / back button
                          SizedBox(
                            width: data.sr(30).clamp(26.0, 30.0),
                            height: data.sr(30).clamp(26.0, 30.0),
                            child: DecoratedBox(
                              decoration: const BoxDecoration(
                                color: Color(0x33FFFFFF),
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                splashRadius: data.sr(16).clamp(12.0, 16.0),
                                icon: Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: Colors.white,
                                  size: data.sr(13).clamp(11.0, 13.0),
                                ),
                                onPressed: () {
                                  final nav = Navigator.of(context);
                                  if (nav.canPop()) {
                                    nav.pop();
                                  } else {
                                    nav.pushReplacementNamed(
                                      isSigninFlow
                                          ? AppRouter.loginSignupSixSignIn
                                          : AppRouter
                                                .loginSignupFourPhoneNumber,
                                      arguments: {
                                        'phoneNumber': _phoneNumber,
                                        'flow': _flow.value,
                                        if (_allowProfileCompletion)
                                          'allowProfileCompletion': true,
                                        if (_routeFullName.isNotEmpty)
                                          'fullName': _routeFullName,
                                        if (_routeCity.isNotEmpty)
                                          'city': _routeCity,
                                      },
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                          SizedBox(height: data.sy(20)),
                          Text(
                            isSigninFlow
                                ? 'Verify your sign-in OTP'
                                : 'Verify your sign-up OTP',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: data.sp(28).clamp(20.0, 28.0),
                            ),
                          ),
                          SizedBox(height: data.sy(6)),
                          Text(
                            maskedPhone.isNotEmpty
                                ? _otpChannel == 'whatsapp'
                                      ? 'Enter the 6-digit code sent on WhatsApp to $maskedPhone to continue ${isSigninFlow ? 'signing in' : 'creating your account'}.'
                                      : 'Enter the 6-digit code sent to $maskedPhone to continue ${isSigninFlow ? 'signing in' : 'creating your account'}.'
                                : _otpChannel == 'whatsapp'
                                ? 'Enter the 6-digit code sent on WhatsApp.'
                                : 'Enter the 6-digit code sent to your phone.',
                            style: TextStyle(
                              color: const Color(0xFFF4F6F5),
                              fontWeight: FontWeight.w400,
                              fontSize: data.sp(12).clamp(10.0, 12.0),
                              height: 1.3,
                            ),
                          ),
                          SizedBox(height: data.sy(12)),
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              horizontal: data.sx(12),
                              vertical: data.sy(10),
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(data.sr(10)),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: Text(
                              _otpChannel == 'whatsapp'
                                  ? 'The first two attempts are sent on WhatsApp. If WhatsApp attempts are used, we will switch the next resend to phone OTP with a longer wait.'
                                  : 'Phone fallback is active for this session. Phone OTP resend waits longer than WhatsApp resend.',
                              style: TextStyle(
                                color: const Color(0xFFF4F6F5),
                                fontWeight: FontWeight.w500,
                                fontSize: data.sp(11.5).clamp(10.0, 11.5),
                                height: 1.35,
                              ),
                            ),
                          ),
                          SizedBox(height: data.sy(24)),

                          // OTP boxes (visual) + single hidden field (one keyboard session)
                          GestureDetector(
                            onTap: () => _otpFocusNode.requestFocus(),
                            behavior: HitTestBehavior.opaque,
                            child: SizedBox(
                              height: otpBoxSize,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: List.generate(_otpLength, (
                                      index,
                                    ) {
                                      final char = index < otp.length
                                          ? otp[index]
                                          : '';
                                      final filled = char.isNotEmpty;
                                      final hasError = _errorMessage.isNotEmpty;
                                      final showCaret =
                                          _otpFocusNode.hasFocus &&
                                          index == otp.length;
                                      return SizedBox(
                                        width: otpBoxSize,
                                        height: otpBoxSize,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? AppColors.darkSurface
                                                      .withValues(alpha: 0.75)
                                                : Colors.white.withValues(
                                                    alpha: 0.1,
                                                  ),
                                            borderRadius: BorderRadius.circular(
                                              data.sr(8),
                                            ),
                                            border: Border.all(
                                              color: hasError
                                                  ? const Color(0xFFFF6B6B)
                                                  : filled
                                                  ? (isDark
                                                        ? AppColors.darkText
                                                        : const Color(
                                                            0xFFCFD6D2,
                                                          ))
                                                  : (isDark
                                                        ? AppColors.darkBorder
                                                        : const Color(
                                                            0xFFE5E8EC,
                                                          )),
                                              width: hasError ? 1.5 : 1.0,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: char.isNotEmpty
                                              ? Text(
                                                  char,
                                                  style: TextStyle(
                                                    color: isDark
                                                        ? AppColors.darkText
                                                        : const Color(
                                                            0xFF3D444F,
                                                          ),
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: data
                                                        .sp(20)
                                                        .clamp(16.0, 20.0),
                                                  ),
                                                )
                                              : showCaret
                                              ? Container(
                                                  width: 2,
                                                  height: data
                                                      .sy(22)
                                                      .clamp(18.0, 22.0),
                                                  color: const Color(
                                                    0xFF4C8F70,
                                                  ),
                                                )
                                              : const SizedBox.shrink(),
                                        ),
                                      );
                                    }),
                                  ),
                                  Positioned(
                                    left: -1000,
                                    top: 0,
                                    width: 1,
                                    height: 1,
                                    child: Opacity(
                                      opacity: 0,
                                      child: TextField(
                                        controller: _otpController,
                                        focusNode: _otpFocusNode,
                                        keyboardType: TextInputType.number,
                                        textInputAction: TextInputAction.done,
                                        autofillHints: const [
                                          AutofillHints.oneTimeCode,
                                        ],
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          LengthLimitingTextInputFormatter(
                                            _otpLength,
                                          ),
                                        ],
                                        style: const TextStyle(
                                          color: Colors.transparent,
                                          fontSize: 1,
                                          height: 0.01,
                                        ),
                                        cursorColor: Colors.transparent,
                                        showCursor: false,
                                        decoration: const InputDecoration(
                                          border: InputBorder.none,
                                          counterText: '',
                                          isCollapsed: true,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          SizedBox(height: data.sy(10).clamp(8.0, 12.0)),

                          // Error message
                          if (_errorMessage.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(bottom: data.sy(4)),
                              child: Text(
                                _errorMessage,
                                style: TextStyle(
                                  color: const Color(0xFFFF8A80),
                                  fontSize: data.sp(11).clamp(10.0, 12.0),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),

                          // Resend / timer
                          Align(
                            alignment: Alignment.centerRight,
                            child: _isLoading && _secondsRemaining > 0
                                ? const SizedBox.shrink()
                                : _secondsRemaining > 0
                                ? Text(
                                    '${_otpChannel == 'whatsapp' ? 'Resend on WhatsApp' : 'Resend by phone'} in ${_secondsRemaining}s',
                                    style: TextStyle(
                                      color: const Color(0xFFE8ECEA),
                                      fontWeight: FontWeight.w400,
                                      fontSize: data.sp(10).clamp(9.0, 11.0),
                                    ),
                                  )
                                : TextButton(
                                    onPressed: _isLoading
                                        ? null
                                        : _resendOtpViaCubit,
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      _otpChannel == 'whatsapp'
                                          ? 'Resend on WhatsApp'
                                          : 'Resend by phone',
                                      style: TextStyle(
                                        color: const Color(0xFFFFFFFF),
                                        fontWeight: FontWeight.w600,
                                        fontSize: data.sp(11).clamp(9.0, 11.0),
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),

                    // Confirm button — floats above keyboard; background stays fixed
                    Positioned(
                      left: horizontalInset,
                      right: horizontalInset,
                      bottom: confirmBottom,
                      child: SizedBox(
                        width: double.infinity,
                        height: buttonHeight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: canConfirm
                                ? (isDark
                                      ? AppColors.darkSurface
                                      : Colors.white)
                                : (isDark
                                      ? AppColors.darkSurface.withValues(
                                          alpha: 0.5,
                                        )
                                      : Colors.white.withValues(alpha: 0.5)),
                            borderRadius: BorderRadius.circular(data.sr(8)),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(data.sr(8)),
                              onTap: canConfirm ? _verifyOtp : null,
                              child: Center(
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          color: Color(0xFF4C8F70),
                                          strokeWidth: 2.5,
                                        ),
                                      )
                                    : Text(
                                        'Confirm',
                                        style: TextStyle(
                                          color: canConfirm
                                              ? (isDark
                                                    ? AppColors.darkText
                                                    : const Color(0xFF1F242C))
                                              : (isDark
                                                    ? AppColors.darkMutedText
                                                    : const Color(0xFF8A9199)),
                                          fontWeight: FontWeight.w600,
                                          fontSize: data
                                              .sp(14)
                                              .clamp(12.0, 14.0),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
