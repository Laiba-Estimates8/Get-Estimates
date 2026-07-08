import 'dart:async' show StreamSubscription, unawaited;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/features/auth/application/models/sign_up_flow.dart';
import 'package:app/features/auth/application/use_cases/restore_pending_homeowner_auth_use_case.dart';
import 'package:app/features/auth/application/use_cases/start_homeowner_phone_verification_use_case.dart';
import 'package:app/features/auth/data/datasources/homeowner_auth_local_data_source.dart';
import 'package:app/features/auth/data/repositories/homeowner_auth_repository_impl.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/presentation/navigation/homeowner_auth_gate.dart';
import 'package:app/features/auth/presentation/cubit/homeowner_phone_entry_cubit.dart';
import 'package:app/features/auth/presentation/config/otp_channel_entry_options.dart';
import 'package:app/features/auth/presentation/support/otp_auth_resolution_messages.dart';
import 'package:app/features/auth/presentation/support/phone_auth_error_messages.dart';
import 'package:app/features/auth/presentation/widgets/phone_verification_status_dialog.dart';
import 'package:app/features/inspiration_gallery/data/support/inspiration_gallery_image_warmup.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LoginSignupPageFourPhoneNumber extends StatefulWidget {
  const LoginSignupPageFourPhoneNumber({super.key});

  @override
  State<LoginSignupPageFourPhoneNumber> createState() =>
      _LoginSignupPageFourPhoneNumberState();
}

class _LoginSignupPageFourPhoneNumberState
    extends State<LoginSignupPageFourPhoneNumber>
    with WidgetsBindingObserver {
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
  final _phoneFormatter = _PakistanPhoneFormatter();
  final PhoneVerificationDialogController _verificationDialog =
      PhoneVerificationDialogController();
  late final HomeownerPhoneEntryCubit _phoneEntryCubit;
  StreamSubscription<HomeownerPhoneEntryState>? _phoneEntrySubscription;

  bool _agreed = false;
  bool _isLoading = false;
  HomeownerOtpAuthFlow _flow = HomeownerOtpAuthFlow.signup;
  bool _routeArgsRead = false;
  bool _restoredPendingPhoneAuth = false;
  String _routeFullName = '';
  String _routeCity = '';
  String _lastRequestedChannel = 'whatsapp';

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _kVerificationSuccessDelay = Duration(milliseconds: 1200);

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
      _flow = parseHomeownerOtpAuthFlow(args['flow'] as String?);
      _restoredPendingPhoneAuth = args['restoredPhoneAuth'] == true;
      final fullName = args['fullName'];
      if (fullName is String) {
        _routeFullName = fullName.trim();
      }
      final city = args['city'];
      if (city is String) {
        _routeCity = city.trim();
      }
      final phoneNumber = args['phoneNumber'] as String?;
      if (_restoredPendingPhoneAuth && phoneNumber != null) {
        _prefillPhoneNumber(phoneNumber);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(_restorePendingPhoneAuthIfReady());
        });
      }
    }
    if (_routeFullName.isNotEmpty) {
      SignUpFlow.instance.setFullName(_routeFullName);
    }
    if (_routeCity.isNotEmpty) {
      SignUpFlow.instance.setCity(_routeCity);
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
        await _navigateToOtpVerification(navigation.arguments);
        _phoneEntryCubit.clearTransientState();
        return;
      case HomeownerPhoneEntryStatus.verified:
        final resolution = state.resolution;
        if (resolution == null) return;
        await _handleResolution(resolution);
        _phoneEntryCubit.clearTransientState();
        return;
      case HomeownerPhoneEntryStatus.failure:
        await _showVerificationFailure(error: Exception(state.message));
        _phoneEntryCubit.clearTransientState();
        return;
      case HomeownerPhoneEntryStatus.idle:
      case HomeownerPhoneEntryStatus.loading:
        return;
    }
  }

  String get _rawDigits => _phoneController.text.replaceAll(RegExp(r'\D'), '');

  bool get _canSend => _rawDigits.length == 10 && _agreed && !_isLoading;

  bool _isSendOtpLoading(String channel) =>
      _isLoading && _lastRequestedChannel == channel;

  void _prefillPhoneNumber(String phoneNumber) {
    final digits = phoneNumber.replaceAll(RegExp(r'\D'), '');
    final localDigits = digits.startsWith('92') && digits.length >= 12
        ? digits.substring(2)
        : digits;
    _phoneController.text = localDigits.length > 10
        ? localDigits.substring(localDigits.length - 10)
        : localDigits;
    _agreed = true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (_verificationDialog.isVerifying) {
      if (state == AppLifecycleState.inactive ||
          state == AppLifecycleState.paused) {
        HomeownerLogger.info('auth_phone_entry_verification_backgrounded', {
          'feature': 'auth',
          'route': 'login_signup_four',
          'traceId': HomeownerLogger.ensureTraceId('auth'),
          'lifecycleState': state.name,
        });
        _verificationDialog.updateVerifyingMessage(
          message: _kExternalVerificationMessage,
        );
      } else if (state == AppLifecycleState.resumed) {
        HomeownerLogger.info('auth_phone_entry_verification_resumed', {
          'feature': 'auth',
          'route': 'login_signup_four',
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

  Future<void> _navigateToOtpVerification(
    Map<String, Object?> arguments,
  ) async {
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      AppRouter.loginSignupFiveOtpVerification,
      arguments: arguments,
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
      'login_signup_four_get_otp_phone_fallback',
      phoneNumber,
    );
    logPhoneAuthAttemptContext(
      phase: 'login_signup_four_get_otp_phone_fallback',
      phoneNumber: phoneNumber,
      flow: _flow.value,
      currentUser: _authRepository.currentUser,
    );
    await _authRepository.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) async {
        logPhoneAuthCallback(
          'verifyPhoneNumber(verificationCompleted)',
          elapsedMs: stopwatch.elapsedMilliseconds,
        );
        if (!mounted) return;
        try {
          await _authRepository.signInWithPhoneCredential(credential);
          final resolution = await _authRepository.finalizeOtpAuth(
            OtpAuthFinalizeRequest(
              flow: _flow,
              phoneE164: phoneNumber,
              signupDraft: OtpSignupDraft(
                fullName: SignUpFlow.instance.fullName ?? '',
                city: SignUpFlow.instance.city ?? '',
              ),
            ),
          );
          if (!mounted) return;
          setState(() => _isLoading = false);
          await _handleResolution(resolution);
        } catch (e, st) {
          if (!mounted) return;
          setState(() => _isLoading = false);
          if (isFirebaseAuthException(e)) {
            logPhoneAuthException(
              'verificationCompleted(auto-verify)',
              e,
              stackTrace: st,
            );
          } else if (isFirebaseFunctionsException(e)) {
            logPhoneAuthFunctionsException(
              'verificationCompleted(auto-verify)',
              e,
              stackTrace: st,
            );
          } else {
            logPhoneAuthUnexpectedError(
              'verificationCompleted(auto-verify)',
              e,
              stackTrace: st,
            );
          }
          await _showVerificationFailure();
        }
      },
      verificationFailed: (e) async {
        logPhoneAuthCallback(
          'verifyPhoneNumber(verificationFailed)',
          elapsedMs: stopwatch.elapsedMilliseconds,
        );
        final errorDetails = PhoneAuthErrorDetails.from(e);
        if (errorDetails.code == 'missing-recaptcha-token') {
          HomeownerLogger.warning('auth_phone_entry_missing_recaptcha_token', {
            'feature': 'auth',
            'route': 'login_signup_four',
            'traceId': HomeownerLogger.ensureTraceId('auth'),
            'flow': _flow.value,
            'debugMode': kDebugMode,
            'currentUserPresent': _authRepository.currentUser != null,
          });
        }
        if (!mounted) return;
        await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
        logPhoneAuthException(
          'verifyPhoneNumber(verificationFailed)',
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
          'verifyPhoneNumber(codeSent)',
          elapsedMs: stopwatch.elapsedMilliseconds,
          verificationId: verificationId,
          resendToken: resendToken,
        );
        if (!mounted) return;
        setState(() => _isLoading = false);
        await _showVerificationSuccess(
          message:
              'WhatsApp attempts are used. Continue with the OTP we sent to your phone.',
        );
        if (!mounted) return;
        await _navigateToOtpVerification({
          'verificationId': verificationId,
          'phoneNumber': phoneNumber,
          'flow': _flow.value,
          'fullName': SignUpFlow.instance.fullName ?? '',
          'city': SignUpFlow.instance.city ?? '',
          'channel': 'phone',
          'cooldownSeconds': cooldownSeconds,
          'resendAttempt': resendAttempt,
          'phoneFallbackUnlocked': true,
        });
      },
      codeAutoRetrievalTimeout: (_) async {
        logPhoneAuthCallback(
          'verifyPhoneNumber(codeAutoRetrievalTimeout)',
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

    final phoneNumber = '+92$_rawDigits';
    SignUpFlow.instance.setPhone(phoneNumber);
    _lastRequestedChannel = preferredChannel;
    FocusScope.of(context).unfocus();
    await _phoneEntryCubit.sendOtp(
      phoneNumber: phoneNumber,
      flow: _flow,
      fullName: SignUpFlow.instance.fullName ?? '',
      city: SignUpFlow.instance.city ?? '',
      allowProfileCompletion: false,
      preferredChannel: preferredChannel,
    );
  }

  Future<void> _restorePendingPhoneAuthIfReady() async {
    await _phoneEntryCubit.restorePending();
  }

  Future<void> _showVerificationSuccess({required String message}) async {
    if (!mounted) return;
    await _verificationDialog.showSuccess(context, message: message);
    await Future<void>.delayed(_kVerificationSuccessDelay);
  }

  Future<void> _handleResolution(OtpAuthResolution resolution) async {
    HomeownerLogger.info('auth_phone_entry_resolution', {
      'feature': 'auth',
      'route': 'login_signup_four',
      'traceId': HomeownerLogger.ensureTraceId('auth'),
      'status': resolution.status.name,
      'uid': resolution.uid,
      'message': resolution.message,
    });
    switch (resolution.status) {
      case OtpAuthResolutionStatus.signupCreated:
      case OtpAuthResolutionStatus.signinSuccess:
      case OtpAuthResolutionStatus.legacyMigrationCompleted:
        await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
        await HomeownerAuthLocalDataSource.instance.setIsLoggedIn(true);
        if (!mounted) return;
        unawaited(warmInspirationGalleryForSignedInUser());
        await _showVerificationSuccess(
          message:
              resolution.status ==
                  OtpAuthResolutionStatus.legacyMigrationCompleted
              ? 'We found your existing account and signed you in.'
              : 'Your account has been created successfully.',
        );
        if (!mounted) return;
        await HomeownerAuthGate.completeAuthAndResume(context);
        return;
      case OtpAuthResolutionStatus.signupPhoneExists:
        await HomeownerAuthLocalDataSource.instance.clearPendingPhoneAuth();
        if (!mounted) return;
        await AppMessagePopup.show(
          context,
          message: friendlyOtpResolutionMessage(resolution),
          isError: true,
        );
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(
          AppRouter.loginSignupSixSignIn,
          arguments: {'phoneNumber': _phoneController.text},
        );
        return;
      case OtpAuthResolutionStatus.signinNoAccount:
      case OtpAuthResolutionStatus.phoneConflict:
      case OtpAuthResolutionStatus.legacyMigrationRequired:
        throw Exception(friendlyOtpResolutionMessage(resolution));
    }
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
              await _sendOtp(preferredChannel: _lastRequestedChannel);
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fullName = (SignUpFlow.instance.fullName?.trim().isNotEmpty ?? false)
        ? SignUpFlow.instance.fullName!.trim()
        : 'User';

    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      backgroundColor: isDark
          ? AppColors.darkBackground
          : const Color(0xFFF0F5F3),
      builder: (context, data) {
        final useTabletPhotoFit = data.width >= 700;
        final isTabletLandscape = useTabletPhotoFit && data.width > data.height;
        final logoWidth =
            (data.width *
                    (useTabletPhotoFit
                        ? (isTabletLandscape ? 0.36 : 0.54)
                        : 0.92))
                .clamp(260.0, 460.0);
        final logoLeft = (data.width - logoWidth) / 2;
        final cardWidth = homeOwnerConstrainedContentWidth(
          data,
          phoneWidthFactor: 0.88,
          tabletWidthFactor: 0.48,
          minWidth: 320.0,
          maxWidth: 470.0,
        );
        final cardLeft = (data.width - cardWidth) / 2;
        final defaultCardTop = useTabletPhotoFit
            ? (isTabletLandscape ? data.height * 0.42 : data.height * 0.46)
            : data.sy(327);
        final adjustedCardTop = defaultCardTop;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _goBack(context);
          },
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
              Positioned(
                top: 0,
                left: 0,
                child: SizedBox(
                  width: data.width,
                  height: data.sy(44),
                  child: const ColoredBox(color: Colors.transparent),
                ),
              ),
              Positioned(
                top: useTabletPhotoFit
                    ? data.topOffset +
                          (isTabletLandscape ? data.sy(8) : data.sy(18))
                    : data.sy(64),
                left: logoLeft,
                child: SizedBox(
                  width: logoWidth,
                  height: useTabletPhotoFit
                      ? (isTabletLandscape
                            ? data.height * 0.34
                            : data.height * 0.30)
                      : data.sy(263),
                  child: Image.asset(
                    'assets/images/young_logo_bg.png',
                    fit: BoxFit.contain,
                    alignment: Alignment.topCenter,
                  ),
                ),
              ),
              if (isDark)
                const Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(color: Color(0x42000000)),
                  ),
                ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                top: adjustedCardTop,
                left: cardLeft,
                child: Container(
                  width: cardWidth,
                  padding: EdgeInsets.fromLTRB(
                    data.sx(16),
                    data.sy(16),
                    data.sx(16),
                    data.sy(10),
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : Colors.white,
                    borderRadius: BorderRadius.circular(data.sr(12)),
                    boxShadow: isDark
                        ? const []
                        : const [
                            BoxShadow(
                              color: Color(0x66000000),
                              blurRadius: 35,
                              offset: Offset(0, -10),
                            ),
                          ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hey $fullName 👋',
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkMutedText
                              : const Color(0xFF9EA1AB),
                          fontWeight: FontWeight.w400,
                          fontSize: data.sp(13).clamp(10.0, 13.0),
                        ),
                      ),
                      SizedBox(height: data.sy(4)),
                      Text(
                        'Verification to access',
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkText
                              : const Color(0xFF4A4A4A),
                          fontWeight: FontWeight.w600,
                          fontSize: data.sp(22).clamp(16.0, 22.0),
                          height: 1.12,
                        ),
                      ),
                      SizedBox(height: data.sy(14)),
                      Text(
                        'Phone number',
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkText
                              : const Color(0xFF303D57),
                          fontWeight: FontWeight.w600,
                          fontSize: data.sp(16).clamp(12.0, 16.0),
                        ),
                      ),
                      SizedBox(height: data.sy(8)),
                      Container(
                        height: data.sy(42).clamp(38.0, 42.0),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : const Color(0xFFCDD2DB),
                          ),
                          borderRadius: BorderRadius.circular(data.sr(8)),
                        ),
                        child: Row(
                          children: [
                            Padding(
                              padding: EdgeInsets.only(left: data.sx(12)),
                              child: Text(
                                '+92',
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.darkText
                                      : const Color(0xFF303D57),
                                  fontWeight: FontWeight.w500,
                                  fontSize: data.sp(15).clamp(11.0, 15.0),
                                ),
                              ),
                            ),
                            Icon(
                              Icons.keyboard_arrow_down,
                              color: const Color(0xFF8C93A1),
                              size: data.sr(18).clamp(14.0, 18.0),
                            ),
                            Container(
                              width: 1,
                              height: data.sy(20),
                              color: isDark
                                  ? AppColors.darkBorder
                                  : const Color(0xFFE4E7EC),
                              margin: EdgeInsets.symmetric(
                                horizontal: data.sx(8),
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                textAlignVertical: TextAlignVertical.center,
                                inputFormatters: <TextInputFormatter>[
                                  FilteringTextInputFormatter.digitsOnly,
                                  _phoneFormatter,
                                ],
                                onChanged: (_) => setState(() {}),
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.darkText
                                      : const Color(0xFF303D57),
                                  fontWeight: FontWeight.w400,
                                  fontSize: data.sp(15).clamp(11.0, 15.0),
                                  height: 1.0,
                                ),
                                decoration: InputDecoration(
                                  isDense: true,
                                  isCollapsed: true,
                                  hintText: '000-0000-000',
                                  hintStyle: TextStyle(
                                    color: isDark
                                        ? AppColors.darkMutedText
                                        : const Color(0xFFC1C6D1),
                                    fontWeight: FontWeight.w400,
                                    fontSize: data.sp(15).clamp(11.0, 15.0),
                                    height: 1.0,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: data.sx(12),
                                    vertical: 0,
                                  ),
                                ),
                              ),
                            ),
                          ],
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
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : const Color(0xFFF6F8F7),
                          borderRadius: BorderRadius.circular(data.sr(10)),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : const Color(0xFFE3E8E5),
                          ),
                        ),
                        child: Text(
                          _restoredPendingPhoneAuth
                              ? 'Continue verification from where you left off. If a secure Google window opens again, return here when it finishes.'
                              : 'For some devices, Google may open a secure verification window before the OTP is sent. Return here afterward and we will continue automatically.',
                          style: TextStyle(
                            color: isDark
                                ? AppColors.darkMutedText
                                : const Color(0xFF65706C),
                            fontWeight: FontWeight.w500,
                            fontSize: data.sp(11.5).clamp(10.0, 11.5),
                            height: 1.35,
                          ),
                        ),
                      ),
                      SizedBox(height: data.sy(12)),
                      Row(
                        children: [
                          SizedBox(
                            width: data.sy(16).clamp(14.0, 16.0),
                            height: data.sy(16).clamp(14.0, 16.0),
                            child: Checkbox(
                              value: _agreed,
                              onChanged: (value) {
                                setState(() => _agreed = value ?? false);
                              },
                              activeColor: const Color(0xFF4C8F70),
                              side: const BorderSide(color: Color(0xFFD1D6DF)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                          SizedBox(width: data.sx(8)),
                          Text(
                            'Agree with Privacy Policy',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.darkMutedText
                                  : const Color(0xFFA9AFBB),
                              fontWeight: FontWeight.w400,
                              fontSize: data.sp(12).clamp(10.0, 12.0),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: data.sy(12)),
                      if (OtpChannelEntryOptions.showWhatsappButton) ...[
                        SizedBox(
                          width: double.infinity,
                          height: data.sy(40).clamp(36.0, 40.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: _canSend
                                    ? const [
                                        Color(0xFF4C8F70),
                                        Color(0xFF3A7057),
                                      ]
                                    : isDark
                                    ? const [
                                        Color(0xFF575757),
                                        Color(0xFF494949),
                                      ]
                                    : const [
                                        Color(0xFFB6C2BD),
                                        Color(0xFFA9B7B1),
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(data.sr(6)),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(data.sr(6)),
                                onTap: _canSend ? () => _sendOtp() : null,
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
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: data
                                                .sp(16)
                                                .clamp(12.0, 16.0),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: data.sy(8).clamp(6.0, 10.0)),
                      ],
                      if (OtpChannelEntryOptions.showPhoneButton)
                        SizedBox(
                          width: double.infinity,
                          height: data.sy(40).clamp(36.0, 40.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: _canSend
                                    ? const [
                                        Color(0xFF4C8F70),
                                        Color(0xFF3A7057),
                                      ]
                                    : isDark
                                    ? const [
                                        Color(0xFF575757),
                                        Color(0xFF494949),
                                      ]
                                    : const [
                                        Color(0xFFB6C2BD),
                                        Color(0xFFA9B7B1),
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(data.sr(6)),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(data.sr(6)),
                                onTap: _canSend
                                    ? () => _sendOtp(preferredChannel: 'phone')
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
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: data
                                                .sp(16)
                                                .clamp(12.0, 16.0),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      SizedBox(height: data.sy(6).clamp(4.0, 8.0)),
                      Center(
                        child: Text.rich(
                          TextSpan(
                            style: TextStyle(
                              color: const Color(0xFFA0A5AE),
                              fontWeight: FontWeight.w400,
                              fontSize: data.sp(11).clamp(9.0, 11.0),
                            ),
                            children: [
                              const TextSpan(
                                text: 'You Already have Account ? ',
                              ),
                              WidgetSpan(
                                alignment: PlaceholderAlignment.baseline,
                                baseline: TextBaseline.alphabetic,
                                child: GestureDetector(
                                  onTap: () {
                                    Navigator.of(context).pushReplacementNamed(
                                      AppRouter.loginSignupSixSignIn,
                                    );
                                  },
                                  child: Text(
                                    'Log in',
                                    style: TextStyle(
                                      color: const Color(0xFF2F7C5C),
                                      fontWeight: FontWeight.w500,
                                      fontSize: data.sp(11).clamp(9.0, 11.0),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Drawn last so taps aren't swallowed by the hero image above.
              Positioned(
                top:
                    MediaQuery.viewPaddingOf(context).top +
                    data.sy(54).clamp(44.0, 60.0),
                left: data.sx(20),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(
                    minWidth: data.sr(44).clamp(40.0, 48.0),
                    minHeight: data.sr(44).clamp(40.0, 48.0),
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    overlayColor: Colors.white.withValues(alpha: 0.15),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: data.sr(18).clamp(16.0, 20.0),
                  ),
                  onPressed: () => _goBack(context),
                ),
              ),
            ],
          ), // Stack
        ); // PopScope
      },
    );
  }

  void _goBack(BuildContext context) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
      return;
    }
    nav.pushReplacementNamed(AppRouter.loginSignupThreeSignUpForm);
  }
}

class _PakistanPhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final limited = digits.length > 10 ? digits.substring(0, 10) : digits;
    final formatted = _format(limited);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
      composing: TextRange.empty,
    );
  }

  String _format(String digits) {
    if (digits.isEmpty) return '';
    if (digits.length <= 3) return digits;
    if (digits.length <= 7) {
      return '${digits.substring(0, 3)}-${digits.substring(3)}';
    }
    return '${digits.substring(0, 3)}-${digits.substring(3, 7)}-${digits.substring(7)}';
  }
}
