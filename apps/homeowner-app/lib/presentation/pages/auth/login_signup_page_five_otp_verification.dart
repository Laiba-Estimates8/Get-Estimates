import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/auth/phone_auth_error_messages.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/auth/sign_up_flow.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/data/repositories/authentication_repository.dart';
import 'package:app/presentation/widgets/phone_verification_status_dialog.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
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

  final AuthenticationRepository _authRepository =
      AuthenticationRepository.instance;
  final PhoneVerificationDialogController _verificationDialog =
      PhoneVerificationDialogController();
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
  String _phoneNumber = '';
  bool _isResetFlow = false;
  bool _isSocialSignupFlow = false;
  bool _routeArgsRead = false;
  String _routeFullName = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeArgsRead) return;
    _routeArgsRead = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map) {
      _verificationId = args['verificationId'] as String?;
      _phoneNumber = (args['phoneNumber'] as String?) ?? '';
      final flow = (args['flow'] as String?) ?? '';
      _isResetFlow = flow == 'reset-password';
      _isSocialSignupFlow = flow == 'social-signup';
      final fn = args['fullName'];
      if (fn is String) {
        _routeFullName = fn.trim();
      }
    } else {
      final pending = LocalStorageService.instance.getPendingPhoneAuth();
      if (pending?.hasVerificationId ?? false) {
        _verificationId = pending!.verificationId;
        _phoneNumber = pending.phoneNumber;
        _isResetFlow = pending.flow == 'reset-password';
        _isSocialSignupFlow = pending.flow == 'social-signup';
        _routeFullName = pending.fullName.trim();
      }
    }
    _startResendTimer();
    _otpController.addListener(_onOtpTextChanged);
    _otpFocusNode.addListener(_onOtpFocusChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _resendTimer?.cancel();
    _otpController.removeListener(_onOtpTextChanged);
    _otpFocusNode.removeListener(_onOtpFocusChanged);
    _otpController.dispose();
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
        appDebugLog(
          '[PhoneAuth] login_signup_five lifecycle=$state while resend verification in progress.',
        );
        _verificationDialog.updateVerifyingMessage(
          message: _kExternalVerificationMessage,
        );
      } else if (state == AppLifecycleState.resumed) {
        appDebugLog(
          '[PhoneAuth] login_signup_five resumed while resend verification in progress.',
        );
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

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() => _secondsRemaining = _initialResendSeconds);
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

  Future<void> _applyPhoneCredential(PhoneAuthCredential credential) async {
    final signupName = _resolvedSignupFullName();
    final nameArg = signupName.isNotEmpty ? signupName : null;
    await _authRepository.completePhoneVerification(
      credential: credential,
      phoneNumber: _phoneNumber,
      fullNameFromSignup: nameArg,
      linkCurrentUser: _isSocialSignupFlow,
    );
  }

  Future<void> _verifyOtp() async {
    final verificationId = _verificationId;
    if (verificationId == null || verificationId.isEmpty) {
      setState(
        () => _errorMessage = 'Session expired. Please go back and resend.',
      );
      return;
    }

    final otp = _otpController.text;
    if (otp.length != _otpLength) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final credential = _authRepository.createPhoneCredential(
        verificationId: verificationId,
        smsCode: otp,
      );
      await _applyPhoneCredential(credential);
      await LocalStorageService.instance.clearPendingPhoneAuth();

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (_isResetFlow) {
        Navigator.of(context).pushReplacementNamed(AppRouter.changePassword);
      } else {
        await LocalStorageService.instance.setIsLoggedIn(true);
        if (!mounted) return;
        unawaited(FirestoreImagePrecache.warmGalleryForSignedInUser());
        Navigator.of(
          context,
        ).pushReplacementNamed(AppRouter.homeOwnerInterface);
      }
    } on FirebaseAuthException catch (e, st) {
      if (!mounted) return;
      logPhoneAuthException('verifyOtp(submitSmsCode)', e, stackTrace: st);
      _clearOtp();
      setState(() {
        _isLoading = false;
        _errorMessage = friendlyPhoneOtpSubmitMessage(e);
      });
    } catch (e, st) {
      if (!mounted) return;
      appDebugLog('[PhoneAuth] verifyOtp(non-Firebase): $e');
      appDebugStack(stackTrace: st);
      setState(() {
        _isLoading = false;
        _errorMessage = 'Verification failed. Please try again.';
      });
    }
  }

  Future<void> _resendOtp() async {
    final phone = _phoneNumber.isNotEmpty ? _phoneNumber : '';
    if (phone.isEmpty) return;

    _clearOtp();
    setState(() {
      _errorMessage = '';
      _isLoading = true;
    });
    await LocalStorageService.instance.savePendingPhoneAuth(
      phoneNumber: phone,
      flow: _isResetFlow
          ? 'reset-password'
          : (_isSocialSignupFlow ? 'social-signup' : ''),
      fullName: _resolvedSignupFullName(),
    );
    if (!mounted) return;
    await _showVerifyingDialog();

    try {
      final stopwatch = Stopwatch()..start();
      logVerifyPhoneNumberRequest('login_signup_five_resend', phone);
      logPhoneAuthAttemptContext(
        phase: 'login_signup_five_resend',
        phoneNumber: phone,
        flow: _isResetFlow
            ? 'reset-password'
            : (_isSocialSignupFlow ? 'social-signup' : 'phone-signup'),
        currentUser: _authRepository.currentUser,
      );
      await _authRepository.verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          logPhoneAuthCallback(
            'resend.verifyPhoneNumber(verificationCompleted)',
            elapsedMs: stopwatch.elapsedMilliseconds,
          );
          if (!mounted) return;
          try {
            await _applyPhoneCredential(credential);
            await LocalStorageService.instance.clearPendingPhoneAuth();
            if (!mounted) return;
            setState(() => _isLoading = false);
            await _showVerificationSuccess(
              message: 'Your app has been verified successfully.',
            );
            if (!mounted) return;
            if (_isResetFlow) {
              Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.changePassword);
            } else {
              await LocalStorageService.instance.setIsLoggedIn(true);
              if (!mounted) return;
              unawaited(FirestoreImagePrecache.warmGalleryForSignedInUser());
              Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.homeOwnerInterface);
            }
          } on FirebaseAuthException catch (e, st) {
            if (!mounted) return;
            logPhoneAuthException(
              'resend.verifyPhoneNumber(verificationCompleted)',
              e,
              stackTrace: st,
            );
            setState(() => _isLoading = false);
            await _showVerificationFailure(error: e);
          } catch (e, st) {
            if (!mounted) return;
            appDebugLog('[PhoneAuth] resend verificationCompleted: $e');
            appDebugStack(stackTrace: st);
            setState(() => _isLoading = false);
            await _showVerificationFailure();
          }
        },
        verificationFailed: (FirebaseAuthException e) async {
          logPhoneAuthCallback(
            'resend.verifyPhoneNumber(verificationFailed)',
            elapsedMs: stopwatch.elapsedMilliseconds,
          );
          if (e.code == 'missing-recaptcha-token') {
            appDebugLog(
              '[PhoneAuth] resend missing-recaptcha-token diagnostics: '
              'debugMode=$kDebugMode resetFlow=$_isResetFlow socialSignup=$_isSocialSignupFlow '
              'currentUserPresent=${_authRepository.currentUser != null}',
            );
          }
          if (!mounted) return;
          await LocalStorageService.instance.clearPendingPhoneAuth();
          logPhoneAuthException(
            'resend.verifyPhoneNumber(verificationFailed)',
            e,
            stackTrace: StackTrace.current,
          );
          setState(() => _isLoading = false);
          await _showVerificationFailure(error: e);
        },
        codeSent: (String verificationId, int? resendToken) async {
          await LocalStorageService.instance
              .updatePendingPhoneAuthVerificationId(verificationId);
          logPhoneAuthCallback(
            'resend.verifyPhoneNumber(codeSent)',
            elapsedMs: stopwatch.elapsedMilliseconds,
            verificationId: verificationId,
            resendToken: resendToken,
          );
          if (!mounted) return;
          setState(() {
            _verificationId = verificationId;
            _isLoading = false;
          });
          await _showVerificationSuccess(
            message: 'Verification successful. A new OTP has been sent.',
          );
          if (!mounted) return;
          _startResendTimer();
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
    } catch (e, st) {
      if (!mounted) return;
      await LocalStorageService.instance.clearPendingPhoneAuth();
      appDebugLog('[PhoneAuth] resend verifyPhoneNumber outer catch: $e');
      appDebugStack(stackTrace: st);
      setState(() => _isLoading = false);
      await _showVerificationFailure(
        error: e is FirebaseAuthException ? e : null,
      );
    }
  }

  Future<void> _showVerificationSuccess({required String message}) async {
    if (!mounted) return;
    await _verificationDialog.showSuccess(context, message: message);
    await Future<void>.delayed(_kVerificationSuccessDelay);
  }

  Future<void> _showVerificationFailure({FirebaseAuthException? error}) async {
    if (!mounted) return;
    final isRateLimited = error?.code == 'too-many-requests';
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
              await _resendOtp();
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                                      AppRouter.loginSignupFourPhoneNumber,
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                          SizedBox(height: data.sy(20)),
                          Text(
                            'Verify Your OTP',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: data.sp(28).clamp(20.0, 28.0),
                            ),
                          ),
                          SizedBox(height: data.sy(6)),
                          Text(
                            maskedPhone.isNotEmpty
                                ? 'Enter the 6-digit code sent to $maskedPhone'
                                : 'Enter the 6-digit code sent to your phone',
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
                              'If Google opens a secure verification window during resend, complete it and come back here. We will keep your place and continue automatically.',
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
                                    'Resend in ${_secondsRemaining}s',
                                    style: TextStyle(
                                      color: const Color(0xFFE8ECEA),
                                      fontWeight: FontWeight.w400,
                                      fontSize: data.sp(10).clamp(9.0, 11.0),
                                    ),
                                  )
                                : TextButton(
                                    onPressed: _isLoading ? null : _resendOtp,
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      'Resend OTP',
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
