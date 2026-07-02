import 'dart:async' show unawaited;

import 'package:app/core/di/injection.dart';
import 'package:app/core/utils/app_router.dart';
import 'package:app/core/auth/phone_auth_error_messages.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/features/auth/data/repositories/authentication_repository.dart';
import 'package:app/features/auth/domain/usecases/clear_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/complete_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/resolve_post_auth_route_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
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

class LoginSignupPageFourPhoneNumber extends StatefulWidget {
  const LoginSignupPageFourPhoneNumber({super.key});

  @override
  State<LoginSignupPageFourPhoneNumber> createState() =>
      _LoginSignupPageFourPhoneNumberState();
}

class _LoginSignupPageFourPhoneNumberState
    extends State<LoginSignupPageFourPhoneNumber>
    with WidgetsBindingObserver {
  late final VerifyPhoneNumberUseCase _verifyPhoneNumber =
      getIt<VerifyPhoneNumberUseCase>();
  late final CompletePhoneVerificationUseCase _completePhoneVerification =
      getIt<CompletePhoneVerificationUseCase>();
  late final LoadAuthSignUpDraftUseCase _loadDraft =
      getIt<LoadAuthSignUpDraftUseCase>();
  late final SaveAuthSignUpDraftUseCase _saveDraft =
      getIt<SaveAuthSignUpDraftUseCase>();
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
  late final AuthenticationRepository _authRepository =
      getIt<AuthenticationRepository>();
  late final UpdatePendingPhoneVerificationUseCase
  _updatePendingPhoneVerification =
      getIt<UpdatePendingPhoneVerificationUseCase>();
  final TextEditingController _phoneController = TextEditingController();
  final _phoneFormatter = _PakistanPhoneFormatter();
  final PhoneVerificationDialogController _verificationDialog =
      PhoneVerificationDialogController();

  bool _agreed = false;
  bool _isLoading = false;
  String _flowKind = 'phone-signup';
  bool _routeArgsRead = false;
  bool _restoredPendingPhoneAuth = false;

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _kVerificationSuccessDelay = Duration(milliseconds: 1200);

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
      final flow = RouteArgs.string(args, 'flow')?.trim();
      if (flow != null && flow.isNotEmpty) {
        _flowKind = flow;
      }
      _restoredPendingPhoneAuth =
          RouteArgs.boolValue(args, 'restoredPhoneAuth') == true;
      final phoneNumber = RouteArgs.string(args, 'phoneNumber');
      if (_restoredPendingPhoneAuth && phoneNumber != null) {
        _prefillPhoneNumber(phoneNumber);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(_restorePendingPhoneAuthIfReady());
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _phoneController.dispose();
    _verificationDialog.disposeController();
    super.dispose();
  }

  String get _rawDigits => _phoneController.text.replaceAll(RegExp(r'\D'), '');

  bool get _canSend => _rawDigits.length == 10 && _agreed && !_isLoading;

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
    if (state == AppLifecycleState.resumed &&
        mounted &&
        _verificationDialog.needsRestore) {
      unawaited(_verificationDialog.ensureVisible(context));
    }
  }

  Future<void> _sendOtp() async {
    if (!_canSend) return;

    FocusScope.of(context).unfocus();
    final phoneNumber = '+92$_rawDigits';
    final draft = _loadDraft();
    await _saveDraft(draft.copyWith(phoneNumber: phoneNumber));

    setState(() => _isLoading = true);
    await _savePendingPhoneVerification(
      phoneNumber: phoneNumber,
      flow: _flowKind,
      fullName: draft.fullName,
    );
    if (!mounted) return;
    await _verificationDialog.showVerifying(context);

    try {
      final stopwatch = Stopwatch()..start();
      logVerifyPhoneNumberRequest('fabricator_signup_get_otp', phoneNumber);
      logPhoneAuthAttemptContext(
        phase: 'fabricator_signup_get_otp',
        phoneNumber: phoneNumber,
        flow: _flowKind,
        currentUser: _authRepository.currentUser,
      );
      await _verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          logPhoneAuthCallback(
            'fabricator.verifyPhoneNumber(verificationCompleted)',
            elapsedMs: stopwatch.elapsedMilliseconds,
          );
          if (!mounted) return;
          try {
            final signupName = draft.fullName.trim();
            final nameArg = signupName.isNotEmpty ? signupName : null;
            await _completePhoneVerification(
              credential: credential,
              phoneNumber: phoneNumber,
              fullNameFromSignup: nameArg,
              signUpPassword: draft.password,
              fallbackToSignInIfCurrentUserMissing: true,
            );
            await _clearPendingPhoneVerification();
            if (!mounted) return;
            setState(() => _isLoading = false);
            await _showVerificationSuccess(
              message: 'Your phone was verified successfully.',
            );
            await _navigateAfterVerification();
          } catch (e, st) {
            if (!mounted) return;
            appDebugLog(
              '[FabricatorPhoneAuth] verificationCompleted failed: $e',
            );
            appDebugStack(
              label: '[FabricatorPhoneAuth] verificationCompleted',
              stackTrace: st,
            );
            setState(() => _isLoading = false);
            if (e is FirebaseAuthException) {
              logPhoneAuthException(
                'fabricator.verificationCompleted(auto-verify)',
                e,
                stackTrace: st,
              );
            }
            await _showVerificationFailure();
          }
        },
        verificationFailed: (FirebaseAuthException e) async {
          logPhoneAuthCallback(
            'fabricator.verifyPhoneNumber(verificationFailed)',
            elapsedMs: stopwatch.elapsedMilliseconds,
          );
          if (e.code == 'missing-recaptcha-token') {
            appDebugLog(
              '[FabricatorPhoneAuth] missing-recaptcha-token diagnostics: '
              'debugMode=$kDebugMode flow=$_flowKind currentUserPresent=${_authRepository.currentUser != null}',
            );
          }
          if (!mounted) return;
          await _clearPendingPhoneVerification();
          logPhoneAuthException(
            'fabricator.verifyPhoneNumber(verificationFailed)',
            e,
            stackTrace: StackTrace.current,
          );
          setState(() => _isLoading = false);
          await _showVerificationFailure(error: e);
        },
        codeSent: (String verificationId, int? resendToken) async {
          await _updatePendingPhoneVerification(verificationId);
          logPhoneAuthCallback(
            'fabricator.verifyPhoneNumber(codeSent)',
            elapsedMs: stopwatch.elapsedMilliseconds,
            verificationId: verificationId,
            resendToken: resendToken,
          );
          if (!mounted) return;
          setState(() => _isLoading = false);
          await _showVerificationSuccess(
            message: 'Continue with the OTP we sent to your phone.',
          );
          if (!mounted) return;
          context.goNamed(
            AppRouter.loginSignupFiveOtpVerification,
            extra: {
              'verificationId': verificationId,
              'phoneNumber': phoneNumber,
              'flow': _flowKind,
              'fullName': draft.fullName,
            },
          );
        },
        codeAutoRetrievalTimeout: (_) async {
          logPhoneAuthCallback(
            'fabricator.verifyPhoneNumber(codeAutoRetrievalTimeout)',
            elapsedMs: stopwatch.elapsedMilliseconds,
          );
          if (!mounted) return;
          setState(() => _isLoading = false);
          if (_verificationDialog.state == PhoneVerificationUiState.verifying) {
            await _showVerificationFailure();
          }
        },
      );
    } catch (e, stackTrace) {
      if (!mounted) return;
      await _clearPendingPhoneVerification();
      setState(() => _isLoading = false);
      if (e is FirebaseAuthException) {
        logPhoneAuthException(
          'fabricator.verifyPhoneNumber(outerCatch)',
          e,
          stackTrace: stackTrace,
        );
      } else {
        appDebugLog('[FabricatorPhoneAuth] outer catch: $e');
        appDebugStack(stackTrace: stackTrace);
      }
      await _showVerificationFailure(
        error: e is FirebaseAuthException ? e : null,
      );
    }
  }

  Future<void> _navigateAfterVerification() async {
    await _setLoggedIn(true);
    if (!mounted) return;
    final route = await _resolvePostAuthRoute();
    if (!mounted) return;
    context.goNamed(route);
  }

  Future<void> _restorePendingPhoneAuthIfReady() async {
    setState(() => _isLoading = true);
    await _verificationDialog.showVerifying(context);
    for (final delay in const [
      Duration(milliseconds: 400),
      Duration(milliseconds: 1200),
      Duration(milliseconds: 2400),
    ]) {
      await Future<void>.delayed(delay);
      if (!mounted) return;
      final pending = _loadPendingPhoneVerification();
      if (pending?.hasVerificationId ?? false) {
        setState(() => _isLoading = false);
        await _showVerificationSuccess(
          message: 'Continue with the OTP we sent to your phone.',
        );
        if (!mounted) return;
        context.goNamed(
          AppRouter.loginSignupFiveOtpVerification,
          extra: pending!.toRouteArguments(),
        );
        return;
      }
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (_verificationDialog.state == PhoneVerificationUiState.verifying) {
      await _showVerificationFailure();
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
              await _sendOtp();
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = _loadDraft();
    final fullName = draft.fullName.trim().isNotEmpty
        ? draft.fullName.trim()
        : 'Fabricator';
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/ls_page_4_bg.png'),
          fit: BoxFit.cover,
        ),
      ),
      builder: (context, data) {
        final isDark = AppColors.isDark(context);
        final cardColor = isDark
            ? AppColors.darkSurfaceElevated.withValues(alpha: 0.96)
            : Colors.white;
        final shadowColor = isDark
            ? const Color(0x33000000)
            : const Color(0x66000000);
        final titleColor = AppColors.textFor(context);
        final fieldColor = isDark
            ? AppColors.darkText
            : const Color(0xFF303D57);
        final secondaryColor = AppColors.mutedFor(context);
        final borderColor = AppColors.borderFor(context);
        final fieldSurface = isDark
            ? AppColors.darkSurface.withValues(alpha: 0.92)
            : const Color(0xFFF7FAF8);
        final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
        final defaultCardTop = data.sy(327);
        final adjustedCardTop = (defaultCardTop - (keyboardInset * 0.7)).clamp(
          data.sy(120),
          defaultCardTop,
        );

        return Stack(
          children: [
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
              top: data.sy(64),
              left: data.sx(-10),
              child: SizedBox(
                width: data.sx(394),
                height: data.sy(263),
                child: Image.asset(
                  'assets/images/young_logo_bg.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              top: adjustedCardTop,
              left: data.sx(16),
              child: Container(
                width: data.sx(343),
                padding: EdgeInsets.fromLTRB(
                  data.sx(16),
                  data.sy(16),
                  data.sx(16),
                  data.sy(10),
                ),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  boxShadow: [
                    BoxShadow(
                      color: shadowColor,
                      blurRadius: 35,
                      offset: const Offset(0, -10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hey $fullName',
                      style: TextStyle(
                        color: secondaryColor,
                        fontWeight: FontWeight.w400,
                        fontSize: data.sp(13).clamp(10.0, 13.0),
                      ),
                    ),
                    SizedBox(height: data.sy(4)),
                    Text(
                      'Verify your phone',
                      style: TextStyle(
                        color: titleColor,
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(22).clamp(16.0, 22.0),
                        height: 1.12,
                      ),
                    ),
                    SizedBox(height: data.sy(14)),
                    Text(
                      'Phone number',
                      style: TextStyle(
                        color: titleColor,
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(16).clamp(12.0, 16.0),
                      ),
                    ),
                    SizedBox(height: data.sy(8)),
                    Container(
                      height: data.sy(46).clamp(42.0, 48.0),
                      decoration: BoxDecoration(
                        color: fieldSurface,
                        border: Border.all(color: borderColor),
                        borderRadius: BorderRadius.circular(data.sr(12)),
                      ),
                      child: Row(
                        children: [
                          Padding(
                            padding: EdgeInsets.only(left: data.sx(12)),
                            child: Text(
                              '+92',
                              style: TextStyle(
                                color: fieldColor,
                                fontWeight: FontWeight.w500,
                                fontSize: data.sp(15).clamp(11.0, 15.0),
                              ),
                            ),
                          ),
                          Icon(
                            Icons.keyboard_arrow_down,
                            color: secondaryColor,
                            size: data.sr(18).clamp(14.0, 18.0),
                          ),
                          Container(
                            width: 1,
                            height: data.sy(20),
                            color: borderColor,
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
                              cursorColor: AppColors.primaryGrStart,
                              style: TextStyle(
                                color: fieldColor,
                                fontWeight: FontWeight.w500,
                                fontSize: data.sp(15).clamp(11.0, 15.0),
                                height: 1.0,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                isCollapsed: true,
                                hintText: '300-0000-000',
                                hintStyle: TextStyle(
                                  color: secondaryColor,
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
                            side: BorderSide(color: borderColor),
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
                            color: secondaryColor,
                            fontWeight: FontWeight.w400,
                            fontSize: data.sp(12).clamp(10.0, 12.0),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: data.sy(12)),
                    SizedBox(
                      width: double.infinity,
                      height: data.sy(40).clamp(36.0, 40.0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: _canSend
                                ? const [Color(0xFF4C8F70), Color(0xFF3A7057)]
                                : const [Color(0xFFB6C2BD), Color(0xFFA9B7B1)],
                          ),
                          borderRadius: BorderRadius.circular(data.sr(6)),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(data.sr(6)),
                            onTap: _canSend ? _sendOtp : null,
                            child: Center(
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      'Get OTP',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: data.sp(16).clamp(12.0, 16.0),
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
                            color: secondaryColor,
                            fontWeight: FontWeight.w400,
                            fontSize: data.sp(11).clamp(9.0, 11.0),
                          ),
                          children: [
                            const TextSpan(text: 'Already have an account? '),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.baseline,
                              baseline: TextBaseline.alphabetic,
                              child: GestureDetector(
                                onTap: () {
                                  context.goNamed(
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
          ],
        );
      },
    );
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
