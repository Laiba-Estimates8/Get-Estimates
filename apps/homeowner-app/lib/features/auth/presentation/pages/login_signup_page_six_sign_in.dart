import 'dart:async' show StreamSubscription, unawaited;
import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/models/sign_up_flow.dart';
import 'package:app/features/auth/application/use_cases/restore_pending_homeowner_auth_use_case.dart';
import 'package:app/features/auth/application/use_cases/start_homeowner_phone_verification_use_case.dart';
import 'package:app/features/auth/data/datasources/homeowner_auth_local_data_source.dart';
import 'package:app/features/auth/data/repositories/homeowner_auth_repository_impl.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/presentation/cubit/homeowner_phone_entry_cubit.dart';
import 'package:app/features/auth/presentation/config/otp_channel_entry_options.dart';
import 'package:app/features/auth/presentation/navigation/homeowner_auth_gate.dart';
import 'package:app/features/auth/presentation/support/otp_auth_resolution_messages.dart';
import 'package:app/features/auth/presentation/support/phone_auth_error_messages.dart';
import 'package:app/features/auth/presentation/widgets/homeowner_guest_profile_completion_sheet.dart';
import 'package:app/features/auth/presentation/widgets/pakistan_phone_formatter.dart';
import 'package:app/features/auth/presentation/widgets/phone_verification_status_dialog.dart';
import 'package:app/features/inspiration_gallery/data/support/inspiration_gallery_image_warmup.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/legal_dialog.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LoginSignupPageSixSignIn extends StatefulWidget {
  const LoginSignupPageSixSignIn({super.key});

  @override
  State<LoginSignupPageSixSignIn> createState() =>
      _LoginSignupPageSixSignInState();
}

class _LoginSignupPageSixSignInState extends State<LoginSignupPageSixSignIn>
    with WidgetsBindingObserver {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const String _kInitialVerificationMessage =
      'Please wait while we confirm this app installation. '
      'A secure verification window may open if Google needs an extra check.';
  static const String _kExternalVerificationMessage =
      'Complete the secure verification window, then return here. '
      'We will continue automatically as soon as Google responds.';
  static const String _kReturnedVerificationMessage =
      'Welcome back. We are still waiting for Google to finish the secure app check.';

  final HomeownerAuthRepositoryImpl _authRepository =
      HomeownerAuthRepositoryImpl();
  final TextEditingController _phoneController = TextEditingController();
  final _phoneFormatter = PakistanPhoneFormatter();
  final PhoneVerificationDialogController _verificationDialog =
      PhoneVerificationDialogController();
  late final HomeownerPhoneEntryCubit _phoneEntryCubit;
  StreamSubscription<HomeownerPhoneEntryState>? _phoneEntrySubscription;

  bool _hasAcceptedTerms = true;
  bool _isLoading = false;
  bool _routeArgsRead = false;
  bool _restoredPendingPhoneAuth = false;
  bool _allowProfileCompletion = false;
  String _signInError = '';
  final HomeownerOtpAuthFlow _flow = HomeownerOtpAuthFlow.signin;
  String _lastRequestedChannel = 'whatsapp';

  String get _rawPhone =>
      _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
  bool get _canSend =>
      _rawPhone.length == 10 && _hasAcceptedTerms && !_isLoading;

  bool _isSendOtpLoading(String channel) =>
      _isLoading && _lastRequestedChannel == channel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _phoneEntryCubit = HomeownerPhoneEntryCubit(
      StartHomeownerPhoneVerificationUseCase(_authRepository),
      RestorePendingHomeownerAuthUseCase(),
    );
    _phoneEntrySubscription = _phoneEntryCubit.stream.listen(
      _handlePhoneEntryStateChanged,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeArgsRead) return;
    _routeArgsRead = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map) {
      _restoredPendingPhoneAuth = args['restoredPhoneAuth'] == true;
      _allowProfileCompletion = args['allowProfileCompletion'] == true;
      final phoneNumber = args['phoneNumber'] as String?;
      if (phoneNumber != null && phoneNumber.isNotEmpty) {
        _prefillPhoneNumber(phoneNumber);
      }
      if (_restoredPendingPhoneAuth && phoneNumber != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(_restorePendingPhoneAuthIfReady());
        });
      }
    } else {
      final pending = HomeownerAuthLocalDataSource.instance
          .getPendingPhoneAuth();
      if (pending != null) {
        _allowProfileCompletion = pending.allowProfileCompletion;
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_phoneEntrySubscription?.cancel());
    _phoneEntryCubit.close();
    _phoneController.dispose();
    _verificationDialog.disposeController();
    super.dispose();
  }

  Future<void> _handlePhoneEntryStateChanged(
    HomeownerPhoneEntryState state,
  ) async {
    if (!mounted) return;
    setState(() => _isLoading = state.isLoading);
    switch (state.status) {
      case HomeownerPhoneEntryStatus.codeSent:
      case HomeownerPhoneEntryStatus.restoredPending:
        final navigation = state.navigation;
        if (navigation == null || navigation.routeName.isEmpty) return;
        await _showVerificationSuccess(
          message: state.message ?? 'Continue with the OTP we sent.',
        );
        if (!mounted) return;
        await _navigateToOtpVerification(
          phoneNumber: (navigation.arguments['phoneNumber'] as String?) ?? '',
          verificationId: navigation.arguments['verificationId'] as String?,
          channel: (navigation.arguments['channel'] as String?) ?? 'phone',
          sessionId: navigation.arguments['sessionId'] as String?,
          cooldownSeconds:
              (navigation.arguments['cooldownSeconds'] as int?) ?? 60,
          resendAttempt: (navigation.arguments['resendAttempt'] as int?) ?? 0,
          phoneFallbackUnlocked:
              navigation.arguments['phoneFallbackUnlocked'] == true,
        );
        _phoneEntryCubit.clearTransientState();
        return;
      case HomeownerPhoneEntryStatus.verified:
        final resolution = state.resolution;
        if (resolution == null) return;
        await _handleResolvedSignInResolution(resolution);
        _phoneEntryCubit.clearTransientState();
        return;
      case HomeownerPhoneEntryStatus.failure:
        final message = state.message?.trim() ?? '';
        if (message.isNotEmpty) {
          setState(() => _signInError = message);
        }
        await _showVerificationFailure(error: Exception(state.message));
        _phoneEntryCubit.clearTransientState();
        return;
      case HomeownerPhoneEntryStatus.idle:
      case HomeownerPhoneEntryStatus.loading:
        return;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (_verificationDialog.isVerifying) {
      if (state == AppLifecycleState.inactive ||
          state == AppLifecycleState.paused) {
        HomeownerLogger.info('auth_signin_verification_backgrounded', {
          'feature': 'auth',
          'route': 'login_signup_six',
          'traceId': HomeownerLogger.ensureTraceId('auth'),
          'lifecycleState': state.name,
        });
        _verificationDialog.updateVerifyingMessage(
          message: _kExternalVerificationMessage,
        );
      } else if (state == AppLifecycleState.resumed) {
        HomeownerLogger.info('auth_signin_verification_resumed', {
          'feature': 'auth',
          'route': 'login_signup_six',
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

  void _prefillPhoneNumber(String phoneNumber) {
    final digits = phoneNumber.replaceAll(RegExp(r'\D'), '');
    final localDigits = digits.startsWith('92') && digits.length >= 12
        ? digits.substring(2)
        : digits;
    _phoneController.text = localDigits.length > 10
        ? localDigits.substring(localDigits.length - 10)
        : localDigits;
    _hasAcceptedTerms = true;
  }

  // ignore: unused_element
  Future<void> _showVerifyingDialog() {
    return _verificationDialog.showVerifying(
      context,
      title: 'Checking your app…',
      message: _kInitialVerificationMessage,
    );
  }

  // ignore: unused_element
  Future<void> _startPhoneFallbackVerification({
    required String phoneNumber,
    required int cooldownSeconds,
    required int resendAttempt,
  }) async {
    if (!mounted) return;
    await _showVerifyingDialog();
    final stopwatch = Stopwatch()..start();
    logVerifyPhoneNumberRequest(
      'login_signup_six_get_otp_phone_fallback',
      phoneNumber,
    );
    logPhoneAuthAttemptContext(
      phase: 'login_signup_six_get_otp_phone_fallback',
      phoneNumber: phoneNumber,
      flow: _flow.value,
      currentUser: _authRepository.currentUser,
    );
    await _authRepository.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) async {
        logPhoneAuthCallback(
          'login_signup_six.verifyPhoneNumber(verificationCompleted)',
          elapsedMs: stopwatch.elapsedMilliseconds,
        );
        if (!mounted) return;
        try {
          await _authRepository.signInWithPhoneCredential(credential);
          setState(() => _isLoading = false);
          await _finalizeVerifiedSession();
        } catch (e, st) {
          if (!mounted) return;
          if (isFirebaseFunctionsException(e)) {
            logPhoneAuthFunctionsException(
              'login_signup_six.verifyPhoneNumber(verificationCompleted)',
              e,
              stackTrace: st,
            );
          } else {
            logPhoneAuthUnexpectedError(
              'login_signup_six.verifyPhoneNumber(verificationCompleted)',
              e,
              stackTrace: st,
            );
          }
          setState(() => _isLoading = false);
          await _showVerificationFailure();
        }
      },
      verificationFailed: (e) async {
        logPhoneAuthCallback(
          'login_signup_six.verifyPhoneNumber(verificationFailed)',
          elapsedMs: stopwatch.elapsedMilliseconds,
        );
        final errorDetails = PhoneAuthErrorDetails.from(e);
        if (errorDetails.code == 'missing-recaptcha-token') {
          HomeownerLogger.warning('auth_signin_missing_recaptcha_token', {
            'feature': 'auth',
            'route': 'login_signup_six',
            'traceId': HomeownerLogger.ensureTraceId('auth'),
            'debugMode': kDebugMode,
            'currentUserPresent': _authRepository.currentUser != null,
          });
        }
        if (!mounted) return;
        await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
        logPhoneAuthException(
          'login_signup_six.verifyPhoneNumber(verificationFailed)',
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
          'login_signup_six.verifyPhoneNumber(codeSent)',
          elapsedMs: stopwatch.elapsedMilliseconds,
          verificationId: verificationId,
          resendToken: resendToken,
        );
        if (!mounted) return;
        setState(() => _isLoading = false);
        await _showVerificationSuccess(
          message:
              'WhatsApp attempts are used. We sent an OTP to your phone number.',
        );
        await _navigateToOtpVerification(
          phoneNumber: phoneNumber,
          verificationId: verificationId,
          channel: 'phone',
          cooldownSeconds: cooldownSeconds,
          resendAttempt: resendAttempt,
          phoneFallbackUnlocked: true,
        );
      },
      codeAutoRetrievalTimeout: (_) async {
        logPhoneAuthCallback(
          'login_signup_six.verifyPhoneNumber(codeAutoRetrievalTimeout)',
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

  Future<void> _sendOtp({String preferredChannel = 'whatsapp'}) async {
    if (!_canSend) return;

    final phoneNumber = '+92$_rawPhone';
    _lastRequestedChannel = preferredChannel;
    setState(() => _signInError = '');
    FocusScope.of(context).unfocus();
    await _phoneEntryCubit.sendOtp(
      phoneNumber: phoneNumber,
      flow: _flow,
      fullName: '',
      city: '',
      allowProfileCompletion: _allowProfileCompletion,
      preferredChannel: preferredChannel,
    );
  }

  Future<void> _navigateToOtpVerification({
    required String phoneNumber,
    String? verificationId,
    String channel = 'phone',
    String? sessionId,
    int cooldownSeconds = 60,
    int resendAttempt = 0,
    bool phoneFallbackUnlocked = false,
  }) async {
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      AppRouter.loginSignupFiveOtpVerification,
      arguments: {
        'verificationId': verificationId,
        'phoneNumber': phoneNumber,
        'flow': _flow.value,
        'channel': channel,
        if (sessionId?.isNotEmpty ?? false) 'sessionId': sessionId,
        'cooldownSeconds': cooldownSeconds,
        'resendAttempt': resendAttempt,
        if (phoneFallbackUnlocked) 'phoneFallbackUnlocked': true,
        if (_allowProfileCompletion) 'allowProfileCompletion': true,
      },
    );
  }

  Future<void> _restorePendingPhoneAuthIfReady() async {
    await _phoneEntryCubit.restorePending();
  }

  Future<void> _showVerificationSuccess({required String message}) async {
    if (!mounted) return;
    await _verificationDialog.showSuccess(context, message: message);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
  }

  Future<void> _showVerificationFailure({Object? error}) async {
    if (!mounted) return;
    await _verificationDialog.showFailure(
      context,
      title: 'Verification failed',
      message: error == null
          ? 'We could not verify this app installation. Please try again.'
          : friendlyPhoneAuthVerificationMessage(error),
      onRetry: () async {
        if (!mounted) return;
        await _sendOtp(preferredChannel: _lastRequestedChannel);
      },
    );
  }

  Future<void> _finalizeVerifiedSession() async {
    HomeownerLogger.info('auth_signin_finalize_request', {
      'feature': 'auth',
      'route': 'login_signup_six',
      'traceId': HomeownerLogger.ensureTraceId('auth'),
      'flow': _flow.value,
      'phone': HomeownerLogger.redactPhone('+92$_rawPhone'),
      'allowProfileCompletion': _allowProfileCompletion,
    });
    final resolution = await _authRepository.finalizeOtpAuth(
      OtpAuthFinalizeRequest(
        flow: _flow,
        phoneE164: '+92$_rawPhone',
        allowProfileCompletion: _allowProfileCompletion,
      ),
    );
    if (!mounted) return;
    HomeownerLogger.info('auth_signin_finalize_resolution', {
      'feature': 'auth',
      'route': 'login_signup_six',
      'traceId': HomeownerLogger.ensureTraceId('auth'),
      'status': resolution.status.name,
      'uid': resolution.uid,
      'message': resolution.message,
    });
    switch (resolution.status) {
      case OtpAuthResolutionStatus.signinSuccess:
      case OtpAuthResolutionStatus.legacyMigrationCompleted:
      case OtpAuthResolutionStatus.signupCreated:
        await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
        await HomeownerAuthLocalDataSource.instance.setIsLoggedIn(true);
        if (!mounted) return;
        unawaited(warmInspirationGalleryForSignedInUser());
        await _showVerificationSuccess(
          message:
              resolution.status ==
                  OtpAuthResolutionStatus.legacyMigrationCompleted
              ? 'We found your existing account and signed you in.'
              : 'Your sign-in was successful.',
        );
        if (!mounted) return;
        await HomeownerAuthGate.completeAuthAndResume(context);
        return;
      case OtpAuthResolutionStatus.signinNoAccount:
        await _handleSigninNoAccount('+92$_rawPhone');
        return;
      case OtpAuthResolutionStatus.signupPhoneExists:
      case OtpAuthResolutionStatus.phoneConflict:
      case OtpAuthResolutionStatus.legacyMigrationRequired:
        throw Exception(friendlyOtpResolutionMessage(resolution));
    }
  }

  Future<void> _handleResolvedSignInResolution(
    OtpAuthResolution resolution,
  ) async {
    HomeownerLogger.info('auth_signin_resolution', {
      'feature': 'auth',
      'route': 'login_signup_six',
      'traceId': HomeownerLogger.ensureTraceId('auth'),
      'status': resolution.status.name,
      'uid': resolution.uid,
      'message': resolution.message,
    });
    switch (resolution.status) {
      case OtpAuthResolutionStatus.signinSuccess:
      case OtpAuthResolutionStatus.legacyMigrationCompleted:
      case OtpAuthResolutionStatus.signupCreated:
        await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
        await HomeownerAuthLocalDataSource.instance.setIsLoggedIn(true);
        if (!mounted) return;
        unawaited(warmInspirationGalleryForSignedInUser());
        await _showVerificationSuccess(
          message:
              resolution.status ==
                  OtpAuthResolutionStatus.legacyMigrationCompleted
              ? 'We found your existing account and signed you in.'
              : 'Your sign-in was successful.',
        );
        if (!mounted) return;
        await HomeownerAuthGate.completeAuthAndResume(context);
        return;
      case OtpAuthResolutionStatus.signinNoAccount:
        await _handleSigninNoAccount('+92$_rawPhone');
        return;
      case OtpAuthResolutionStatus.signupPhoneExists:
      case OtpAuthResolutionStatus.phoneConflict:
      case OtpAuthResolutionStatus.legacyMigrationRequired:
        throw Exception(friendlyOtpResolutionMessage(resolution));
    }
  }

  void _showLegalDialog(String title) => showLegalDialog(context, title);

  Future<void> _handleSigninNoAccount(String phoneNumber) async {
    if (!_allowProfileCompletion) {
      await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
      if (!mounted) return;
      await AppMessagePopup.show(
        context,
        message: 'No account exists for this phone number yet.',
        isError: true,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        AppRouter.loginSignupThreeSignUpForm,
        arguments: {'phoneNumber': phoneNumber},
      );
      return;
    }

    await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
    if (!mounted) return;
    final draft = await HomeownerGuestProfileCompletionSheet.show(
      context,
      phoneNumber: phoneNumber,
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

    final resolution = await _authRepository.finalizeOtpAuth(
      OtpAuthFinalizeRequest(
        flow: HomeownerOtpAuthFlow.signup,
        phoneE164: phoneNumber,
        signupDraft: draft,
      ),
    );
    if (!mounted) return;
    switch (resolution.status) {
      case OtpAuthResolutionStatus.signupCreated:
      case OtpAuthResolutionStatus.signinSuccess:
      case OtpAuthResolutionStatus.legacyMigrationCompleted:
        await HomeownerAuthLocalDataSource.instance.setIsLoggedIn(true);
        if (!mounted) return;
        unawaited(warmInspirationGalleryForSignedInUser());
        await _showVerificationSuccess(
          message: 'Your account has been created successfully.',
        );
        if (!mounted) return;
        await HomeownerAuthGate.completeAuthAndResume(context);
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
          message: friendlyOtpResolutionMessage(resolution),
          isError: true,
        );
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canSubmit = _canSend;
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : null,
        gradient: isDark
            ? null
            : const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
              ),
      ),
      builder: (context, data) {
        final navBarHeight = MediaQuery.viewPaddingOf(context).bottom;
        final headerWidth = (data.width * 0.8).clamp(280.0, 460.0);
        final headerLeft = (data.width - headerWidth) / 2;
        final cardWidth = homeOwnerConstrainedContentWidth(
          data,
          phoneWidthFactor: 0.9,
          tabletWidthFactor: 0.56,
          minWidth: 320.0,
          maxWidth: 520.0,
        );
        final cardLeft = (data.width - cardWidth) / 2;
        final topBlockTop = data.sy(89).clamp(8.0, 98.0);
        final topBlockHeight = data.sy(190).clamp(150.0, 190.0);
        final desiredCardHeight = data.sy(360).clamp(310.0, 390.0);
        final cardTopMin = topBlockTop + topBlockHeight + data.sy(16);
        final cardBottomGap = math.max(navBarHeight + 16.0, 28.0);
        final cardHeight = data.fitHeight(
          preferredHeight: desiredCardHeight,
          top: cardTopMin,
          minHeight: 250.0,
          bottomSpacing: cardBottomGap,
        );
        final cardTop = data.fitTop(
          preferredTop: data.sy(498),
          childHeight: cardHeight,
          minTop: cardTopMin,
          bottomSpacing: cardBottomGap,
        );

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.loginSignupOne);
            }
          },
          child: Stack(
            children: [
              Positioned(
                top: data.sy(-28),
                left: data.sx(-190),
                child: SizedBox(
                  width: data.sx(649),
                  height: data.sy(840),
                  child: IgnorePointer(
                    child: Image.asset(
                      'assets/images/onboarding_page_2_bg_effect.png',
                      fit: BoxFit.fill,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: data.sy(-8),
                left: 0,
                child: IgnorePointer(
                  child: Container(
                    width: data.width,
                    height: data.sy(445),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.08, 1.0],
                        colors: [
                          Colors.black.withValues(alpha: 0.5),
                          Colors.black.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (isDark)
                const Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(color: Color(0x42000000)),
                  ),
                ),
              Positioned(
                top:
                    MediaQuery.viewPaddingOf(context).top +
                    data.sy(54).clamp(44.0, 60.0),
                left: data.sx(20),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => Navigator.of(
                    context,
                  ).pushReplacementNamed(AppRouter.loginSignupOne),
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: data.sr(22).clamp(18.0, 24.0),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                top: topBlockTop,
                left: headerLeft,
                child: SizedBox(
                  width: headerWidth,
                  child: Column(
                    children: [
                      SizedBox(
                        width: data.sy(74).clamp(58.0, 74.0),
                        height: data.sy(74).clamp(58.0, 74.0),
                        child: Image.asset(
                          'assets/images/ls_page_3_logo.png',
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.phonelink_lock_rounded,
                                color: Colors.white,
                                size: data.sr(30).clamp(22.0, 30.0),
                              ),
                            );
                          },
                        ),
                      ),
                      SizedBox(height: data.sy(15)),
                      Text(
                        'Sign in with OTP',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: data.sy(22).clamp(18.0, 22.0),
                          height: 32 / 22,
                        ),
                      ),
                      SizedBox(height: data.sy(3)),
                      Text(
                        'Enter your phone number and we will send you a one-time verification code.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFFE6E6E6),
                          fontWeight: FontWeight.w400,
                          fontSize: data.sy(14).clamp(11.0, 14.0),
                          height: 24 / 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                top: cardTop,
                left: cardLeft,
                child: Container(
                  width: cardWidth,
                  height: cardHeight,
                  padding: EdgeInsets.fromLTRB(
                    data.sx(21),
                    data.sy(10),
                    data.sx(21),
                    data.sy(10),
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : Colors.white,
                    border: Border.all(
                      color: isDark
                          ? AppColors.darkBorder
                          : const Color(0xFFD7D7D7),
                    ),
                    borderRadius: BorderRadius.circular(data.sy(25)),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Column(
                        children: [
                          Flexible(
                            fit: FlexFit.loose,
                            child: SingleChildScrollView(
                              physics: const ClampingScrollPhysics(),
                              child: Column(
                                children: [
                                  Text.rich(
                                    TextSpan(
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.darkMutedText
                                            : const Color(0xFF999999),
                                        fontWeight: FontWeight.w400,
                                        fontSize: data.sy(14).clamp(11.0, 14.0),
                                        height: 24 / 14,
                                      ),
                                      children: [
                                        const TextSpan(
                                          text: 'Don’t have an account? ',
                                        ),
                                        WidgetSpan(
                                          alignment:
                                              PlaceholderAlignment.baseline,
                                          baseline: TextBaseline.alphabetic,
                                          child: GestureDetector(
                                            onTap: () {
                                              SignUpFlow.instance.setRole(
                                                UserRole.homeOwner,
                                              );
                                              Navigator.of(
                                                context,
                                              ).pushReplacementNamed(
                                                AppRouter
                                                    .loginSignupThreeSignUpForm,
                                              );
                                            },
                                            child: Text(
                                              'Sign Up',
                                              style: TextStyle(
                                                color: const Color(0xFF2F7C5C),
                                                fontWeight: FontWeight.w500,
                                                fontSize: data
                                                    .sy(14)
                                                    .clamp(11.0, 14.0),
                                                height: 24 / 14,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(
                                    height: data.sy(16).clamp(12.0, 20.0),
                                  ),
                                  _SignInPhoneField(
                                    data: data,
                                    controller: _phoneController,
                                    formatter: _phoneFormatter,
                                    isError: _signInError.isNotEmpty,
                                    onChanged: (_) {
                                      if (_signInError.isNotEmpty) {
                                        setState(() => _signInError = '');
                                      } else {
                                        setState(() {});
                                      }
                                    },
                                  ),
                                  SizedBox(
                                    height: data.sy(14).clamp(10.0, 16.0),
                                  ),
                                  Container(
                                    width: double.infinity,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: data.sx(12),
                                      vertical: data.sy(10),
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.06)
                                          : const Color(0xFFF7FAF8),
                                      borderRadius: BorderRadius.circular(
                                        data.sy(12),
                                      ),
                                      border: Border.all(
                                        color: isDark
                                            ? Colors.white.withValues(
                                                alpha: 0.08,
                                              )
                                            : const Color(0xFFE2E8E4),
                                      ),
                                    ),
                                    child: Text(
                                      _restoredPendingPhoneAuth
                                          ? 'Continue your sign-in from where you left off. If a secure Google window opens, come back here when it finishes.'
                                          : 'We only use OTP-based sign-in now. If this phone number does not have an account yet, we will guide you to sign up after verification.',
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.darkMutedText
                                            : const Color(0xFF66707A),
                                        fontWeight: FontWeight.w500,
                                        fontSize: data
                                            .sy(11.5)
                                            .clamp(10.0, 11.5),
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                  if (_signInError.isNotEmpty) ...[
                                    SizedBox(
                                      height: data.sy(10).clamp(8.0, 12.0),
                                    ),
                                    Text(
                                      _signInError,
                                      style: TextStyle(
                                        color: const Color(0xFFD13E3E),
                                        fontWeight: FontWeight.w500,
                                        fontSize: data.sy(11).clamp(9.0, 11.0),
                                      ),
                                    ),
                                  ],
                                  SizedBox(
                                    height: data.sy(16).clamp(12.0, 20.0),
                                  ),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _MiniToggle(
                                        data: data,
                                        isChecked: _hasAcceptedTerms,
                                        onChanged: (value) {
                                          setState(() {
                                            _hasAcceptedTerms = value;
                                          });
                                        },
                                      ),
                                      SizedBox(width: data.sx(10)),
                                      Expanded(
                                        child: Text.rich(
                                          TextSpan(
                                            style: TextStyle(
                                              color: isDark
                                                  ? AppColors.darkText
                                                  : const Color(0xFF090A0A),
                                              fontWeight: FontWeight.w400,
                                              fontSize: data
                                                  .sy(12)
                                                  .clamp(10.0, 12.0),
                                              height: 16 / 12,
                                            ),
                                            children: [
                                              const TextSpan(
                                                text:
                                                    'By continuing with phone OTP, you agree to our ',
                                              ),
                                              TextSpan(
                                                text: 'Terms Conditions',
                                                style: const TextStyle(
                                                  color: Color(0xFF2F7C5C),
                                                ),
                                                recognizer:
                                                    TapGestureRecognizer()
                                                      ..onTap = () =>
                                                          _showLegalDialog(
                                                            'Terms Conditions',
                                                          ),
                                              ),
                                              const TextSpan(text: ' and '),
                                              TextSpan(
                                                text: 'Privacy Policy.',
                                                style: const TextStyle(
                                                  color: Color(0xFF2F7C5C),
                                                ),
                                                recognizer:
                                                    TapGestureRecognizer()
                                                      ..onTap = () =>
                                                          _showLegalDialog(
                                                            'Privacy Policy',
                                                          ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: data.sy(16).clamp(12.0, 20.0)),
                          if (OtpChannelEntryOptions.showWhatsappButton) ...[
                            SizedBox(
                              width: constraints.maxWidth,
                              height: data.sy(50).clamp(44.0, 50.0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: canSubmit
                                        ? const [
                                            Color(0xFF4C8F70),
                                            Color(0xFF3A7057),
                                          ]
                                        : const [
                                            Color(0xFFB6C2BD),
                                            Color(0xFFA9B7B1),
                                          ],
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    data.sy(14),
                                  ),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(
                                      data.sy(14),
                                    ),
                                    onTap: canSubmit ? () => _sendOtp() : null,
                                    child: Center(
                                      child: _isSendOtpLoading('whatsapp')
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2.5,
                                              ),
                                            )
                                          : Text(
                                              'Send WhatsApp OTP',
                                              style: TextStyle(
                                                color: canSubmit
                                                    ? const Color(0xFFF0F5F3)
                                                    : const Color(0xFFDCE5E1),
                                                fontWeight: FontWeight.w600,
                                                fontSize: data
                                                    .sy(14)
                                                    .clamp(12.0, 14.0),
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: data.sy(10).clamp(8.0, 12.0)),
                          ],
                          if (OtpChannelEntryOptions.showPhoneButton)
                            SizedBox(
                              width: constraints.maxWidth,
                              height: data.sy(50).clamp(44.0, 50.0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: canSubmit
                                        ? const [
                                            Color(0xFF4C8F70),
                                            Color(0xFF3A7057),
                                          ]
                                        : const [
                                            Color(0xFFB6C2BD),
                                            Color(0xFFA9B7B1),
                                          ],
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    data.sy(14),
                                  ),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(
                                      data.sy(14),
                                    ),
                                    onTap: canSubmit
                                        ? () => _sendOtp(
                                            preferredChannel: 'phone',
                                          )
                                        : null,
                                    child: Center(
                                      child: _isSendOtpLoading('phone')
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2.5,
                                              ),
                                            )
                                          : Text(
                                              'Send Phone OTP',
                                              style: TextStyle(
                                                color: canSubmit
                                                    ? const Color(0xFFF0F5F3)
                                                    : const Color(0xFFDCE5E1),
                                                fontWeight: FontWeight.w600,
                                                fontSize: data
                                                    .sy(14)
                                                    .clamp(12.0, 14.0),
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniToggle extends StatelessWidget {
  const _MiniToggle({
    required this.data,
    required this.isChecked,
    required this.onChanged,
  });

  final ResponsivePageData data;
  final bool isChecked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = data.sx(30).clamp(26.0, 30.0);
    final height = data.sy(16).clamp(14.0, 16.0);
    final knob = data.sy(11).clamp(9.0, 11.0);
    final pad = (height - knob) / 2;

    return GestureDetector(
      onTap: () => onChanged(!isChecked),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: width,
        height: height,
        padding: EdgeInsets.symmetric(horizontal: pad),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkBorder : const Color(0x1A7A8391),
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: Align(
          alignment: isChecked ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: knob,
            height: knob,
            decoration: BoxDecoration(
              color: const Color(0xFF3F8566),
              borderRadius: BorderRadius.circular(knob / 2),
            ),
          ),
        ),
      ),
    );
  }
}

class _SignInPhoneField extends StatelessWidget {
  const _SignInPhoneField({
    required this.data,
    required this.controller,
    required this.formatter,
    required this.isError,
    this.onChanged,
  });

  final ResponsivePageData data;
  final TextEditingController controller;
  final TextInputFormatter formatter;
  final bool isError;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Phone Number',
          style: TextStyle(
            color: isDark ? AppColors.darkText : const Color(0xFF252233),
            fontWeight: FontWeight.w600,
            fontSize: data.sy(12).clamp(10.0, 12.0),
          ),
        ),
        SizedBox(height: data.sy(8)),
        Container(
          padding: EdgeInsets.only(bottom: data.sy(5)),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isError
                    ? const Color(0xFFD13E3E)
                    : isDark
                    ? AppColors.darkBorder
                    : const Color(0xFFD7D7D7),
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.phone_iphone_outlined,
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFFA2A8B7),
                size: data.sy(16).clamp(12.0, 16.0),
              ),
              SizedBox(width: data.sx(10)),
              Text(
                '+92',
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF646464),
                  fontWeight: FontWeight.w500,
                  fontSize: data.sy(14).clamp(12.0, 14.0),
                ),
              ),
              SizedBox(width: data.sx(8)),
              Icon(
                Icons.keyboard_arrow_down,
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF8C93A1),
                size: data.sy(16).clamp(12.0, 16.0),
              ),
              SizedBox(width: data.sx(8)),
              Container(
                width: 1,
                height: data.sy(18),
                color: isDark ? AppColors.darkBorder : const Color(0xFFE4E7EC),
              ),
              SizedBox(width: data.sx(8)),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  onChanged: onChanged,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    formatter,
                  ],
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF6B6B6B),
                    fontWeight: FontWeight.w400,
                    fontSize: data.sy(14).clamp(12.0, 14.0),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: '300-0000-000',
                    hintStyle: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF6B6B6B),
                      fontWeight: FontWeight.w400,
                      fontSize: data.sy(14).clamp(12.0, 14.0),
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
