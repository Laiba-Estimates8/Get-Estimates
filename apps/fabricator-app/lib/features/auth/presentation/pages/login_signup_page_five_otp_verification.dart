import 'dart:async';

import 'package:app/core/di/injection.dart';
import 'package:app/core/utils/app_router.dart';
import 'package:app/core/auth/phone_auth_error_messages.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/features/auth/data/repositories/authentication_repository.dart';
import 'package:app/features/auth/domain/usecases/clear_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/complete_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/create_phone_credential_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/resolve_post_auth_route_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/set_auth_logged_in_usecase.dart';
import 'package:app/features/auth/domain/usecases/update_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/verify_phone_number_usecase.dart';
import 'package:app/core/shared/presentation/widgets/phone_verification_status_dialog.dart';
import 'package:app/core/shared/presentation/widgets/responsive_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class LoginSignupPageFiveOtpVerification extends StatefulWidget {
  const LoginSignupPageFiveOtpVerification({super.key});

  @override
  State<LoginSignupPageFiveOtpVerification> createState() =>
      _LoginSignupPageFiveOtpVerificationState();
}

class _LoginSignupPageFiveOtpVerificationState
    extends State<LoginSignupPageFiveOtpVerification>
    with WidgetsBindingObserver {
  final AuthenticationRepository _authRepository =
      getIt<AuthenticationRepository>();
  late final CompletePhoneVerificationUseCase _completePhoneVerification =
      getIt<CompletePhoneVerificationUseCase>();
  late final CreatePhoneCredentialUseCase _createPhoneCredential =
      getIt<CreatePhoneCredentialUseCase>();
  late final LoadAuthSignUpDraftUseCase _loadDraft =
      getIt<LoadAuthSignUpDraftUseCase>();
  late final LoadPendingPhoneVerificationUseCase _loadPendingPhoneVerification =
      getIt<LoadPendingPhoneVerificationUseCase>();
  late final ResolvePostAuthRouteUseCase _resolvePostAuthRoute =
      getIt<ResolvePostAuthRouteUseCase>();
  late final SavePendingPhoneVerificationUseCase _savePendingPhoneVerification =
      getIt<SavePendingPhoneVerificationUseCase>();
  late final ClearPendingPhoneVerificationUseCase _clearPendingPhoneVerification =
      getIt<ClearPendingPhoneVerificationUseCase>();
  late final SetAuthLoggedInUseCase _setLoggedIn =
      getIt<SetAuthLoggedInUseCase>();
  late final UpdatePendingPhoneVerificationUseCase
  _updatePendingPhoneVerification =
      getIt<UpdatePendingPhoneVerificationUseCase>();
  late final VerifyPhoneNumberUseCase _verifyPhoneNumber =
      getIt<VerifyPhoneNumberUseCase>();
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
  String _flow = 'phone-signup';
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
    final args = RouteArgs.fromContext(context);
    if (args.isNotEmpty) {
      _verificationId = RouteArgs.string(args, 'verificationId');
      _phoneNumber = RouteArgs.string(args, 'phoneNumber') ?? '';
      final flow = RouteArgs.string(args, 'flow')?.trim();
      if (flow != null && flow.isNotEmpty) {
        _flow = flow;
      }
      final fn = RouteArgs.string(args, 'fullName');
      if (fn != null) {
        _routeFullName = fn.trim();
      }
    } else {
      final pending = _loadPendingPhoneVerification();
      if (pending?.hasVerificationId ?? false) {
        _verificationId = pending!.verificationId;
        _phoneNumber = pending.phoneNumber;
        _flow = pending.flow.isEmpty ? 'phone-signup' : pending.flow;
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
    if (state == AppLifecycleState.resumed &&
        mounted &&
        _verificationDialog.needsRestore) {
      unawaited(_verificationDialog.ensureVisible(context));
    }
  }

  String _resolvedSignupFullName() {
    if (_routeFullName.isNotEmpty) return _routeFullName;
    return _loadDraft().fullName.trim();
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
    await _completePhoneVerification(
      credential: credential,
      phoneNumber: _phoneNumber,
      fullNameFromSignup: nameArg,
      signUpPassword: _loadDraft().password,
    );
  }

  Future<void> _navigateAfterVerification() async {
    await _setLoggedIn(true);
    if (!mounted) return;
    final route = await _resolvePostAuthRoute();
    if (!mounted) return;
    context.goNamed(route);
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
      final credential = _createPhoneCredential(
        verificationId: verificationId,
        smsCode: otp,
      );
      await _applyPhoneCredential(credential);
      await _clearPendingPhoneVerification();
      if (!mounted) return;
      setState(() => _isLoading = false);
      await _navigateAfterVerification();
    } on FirebaseAuthException catch (e, st) {
      if (!mounted) return;
      logPhoneAuthException(
        'fabricator.verifyOtp(submitSmsCode)',
        e,
        stackTrace: st,
      );
      _clearOtp();
      setState(() {
        _isLoading = false;
        _errorMessage = friendlyPhoneOtpSubmitMessage(e);
      });
    } catch (e, st) {
      if (!mounted) return;
      appDebugLog('[FabricatorPhoneAuth] verifyOtp(non-Firebase): $e');
      appDebugStack(stackTrace: st);
      setState(() {
        _isLoading = false;
        _errorMessage = 'Verification failed. Please try again.';
      });
    }
  }

  Future<void> _resendOtp() async {
    final phone = _phoneNumber.trim();
    if (phone.isEmpty) return;

    _clearOtp();
    setState(() {
      _errorMessage = '';
      _isLoading = true;
    });
    await _savePendingPhoneVerification(
      phoneNumber: phone,
      flow: _flow,
      fullName: _resolvedSignupFullName(),
    );
    if (!mounted) return;
    await _verificationDialog.showVerifying(context);

    try {
      final stopwatch = Stopwatch()..start();
      logVerifyPhoneNumberRequest('fabricator_otp_resend', phone);
      logPhoneAuthAttemptContext(
        phase: 'fabricator_otp_resend',
        phoneNumber: phone,
        flow: _flow,
        currentUser: _authRepository.currentUser,
      );
      await _verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          logPhoneAuthCallback(
            'fabricator.resend.verifyPhoneNumber(verificationCompleted)',
            elapsedMs: stopwatch.elapsedMilliseconds,
          );
          if (!mounted) return;
          try {
            await _applyPhoneCredential(credential);
            await _clearPendingPhoneVerification();
            if (!mounted) return;
            setState(() => _isLoading = false);
            await _showVerificationSuccess(
              message: 'Your phone was verified successfully.',
            );
            await _navigateAfterVerification();
          } on FirebaseAuthException catch (e, st) {
            if (!mounted) return;
            logPhoneAuthException(
              'fabricator.resend.verifyPhoneNumber(verificationCompleted)',
              e,
              stackTrace: st,
            );
            setState(() => _isLoading = false);
            await _showVerificationFailure(error: e);
          } catch (e, st) {
            if (!mounted) return;
            appDebugLog(
              '[FabricatorPhoneAuth] resend verificationCompleted: $e',
            );
            appDebugStack(stackTrace: st);
            setState(() => _isLoading = false);
            await _showVerificationFailure();
          }
        },
        verificationFailed: (FirebaseAuthException e) async {
          logPhoneAuthCallback(
            'fabricator.resend.verifyPhoneNumber(verificationFailed)',
            elapsedMs: stopwatch.elapsedMilliseconds,
          );
          if (e.code == 'missing-recaptcha-token') {
            appDebugLog(
              '[FabricatorPhoneAuth] resend missing-recaptcha-token diagnostics: '
              'debugMode=$kDebugMode flow=$_flow currentUserPresent=${_authRepository.currentUser != null}',
            );
          }
          if (!mounted) return;
          await _clearPendingPhoneVerification();
          logPhoneAuthException(
            'fabricator.resend.verifyPhoneNumber(verificationFailed)',
            e,
            stackTrace: StackTrace.current,
          );
          setState(() => _isLoading = false);
          await _showVerificationFailure(error: e);
        },
        codeSent: (String verificationId, int? resendToken) async {
          await _updatePendingPhoneVerification(verificationId);
          logPhoneAuthCallback(
            'fabricator.resend.verifyPhoneNumber(codeSent)',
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
            message: 'A new OTP has been sent to your phone.',
          );
          if (!mounted) return;
          _startResendTimer();
        },
        codeAutoRetrievalTimeout: (_) async {
          logPhoneAuthCallback(
            'fabricator.resend.verifyPhoneNumber(codeAutoRetrievalTimeout)',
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
      await _clearPendingPhoneVerification();
      appDebugLog('[FabricatorPhoneAuth] resend outer catch: $e');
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
          ? 'We could not verify this phone number. Please try again.'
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
      statusBarForegroundColor: Colors.white,
      backgroundColor: isDark
          ? AppColors.darkBackground
          : const Color(0xFFF0F5F3),
      builder: (context, data) {
        final useTabletPhotoFit = data.width >= 700;
        final bottomSafeInset = data.bottomOffset;
        final contentWidth = data.width >= 700
            ? (data.width * 0.5).clamp(300.0, 460.0)
            : (data.width * 0.88).clamp(300.0, 460.0);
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
                                    context.goNamed(
                                      AppRouter.loginSignupFourPhoneNumber,
                                      extra: {'flow': _flow},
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
                          SizedBox(height: data.sy(24)),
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
