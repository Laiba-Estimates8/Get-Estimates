import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/auth/phone_auth_error_messages.dart';
import 'package:app/core/auth/phone_signup_profile_sync.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/auth/sign_up_flow.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LoginSignupPageFiveOtpVerification extends StatefulWidget {
  const LoginSignupPageFiveOtpVerification({super.key});

  @override
  State<LoginSignupPageFiveOtpVerification> createState() =>
      _LoginSignupPageFiveOtpVerificationState();
}

class _LoginSignupPageFiveOtpVerificationState
    extends State<LoginSignupPageFiveOtpVerification> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _otpLength = 6;
  static const _initialResendSeconds = 60;

  late final List<TextEditingController> _otpControllers = List.generate(
    _otpLength,
    (_) => TextEditingController(),
  );
  late final List<FocusNode> _otpFocusNodes = List.generate(
    _otpLength,
    (_) => FocusNode(),
  );

  int _secondsRemaining = _initialResendSeconds;
  Timer? _resendTimer;
  bool _isLoading = false;
  String _errorMessage = '';

  // Set from route args
  String? _verificationId;
  String _phoneNumber = '';
  bool _isResetFlow = false;
  bool _isSocialSignupFlow = false;
  bool _routeArgsRead = false;
  /// Carried from phone step so name survives app restart during OTP.
  String _routeFullName = '';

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
    }
    _startResendTimer();
  }

  String _resolvedSignupFullName() {
    if (_routeFullName.isNotEmpty) return _routeFullName;
    return SignUpFlow.instance.fullName?.trim() ?? '';
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final n in _otpFocusNodes) {
      n.dispose();
    }
    super.dispose();
  }

  // ─── Timer ──────────────────────────────────────────────────────────────────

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

  // ─── OTP input ──────────────────────────────────────────────────────────────

  void _onOtpChanged(int index, String value) {
    setState(() => _errorMessage = '');
    if (value.isNotEmpty && index < _otpLength - 1) {
      _otpFocusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _otpFocusNodes[index - 1].requestFocus();
    }
    setState(() {});
  }

  void _clearOtp() {
    for (final c in _otpControllers) {
      c.clear();
    }
    _otpFocusNodes.first.requestFocus();
    setState(() {});
  }

  /// Google/Apple signup: link phone to the existing user. Phone-only: sign in.
  Future<void> _applyPhoneCredential(PhoneAuthCredential credential) async {
    final signupName = _resolvedSignupFullName();
    final nameArg = signupName.isNotEmpty ? signupName : null;

    if (_isSocialSignupFlow) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'no-current-user',
          message: 'Session expired.',
        );
      }
      await user.linkWithCredential(credential);
      final phone = _phoneNumber;
      if (phone.isNotEmpty) {
        final u = FirebaseAuth.instance.currentUser ?? user;
        await mergeUserDocAfterPhoneSignIn(
          user: u,
          phoneNumber: phone,
          fullNameFromSignup: nameArg,
        );
      }
    } else {
      await FirebaseAuth.instance.signInWithCredential(credential);
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && _phoneNumber.isNotEmpty) {
        await mergeUserDocAfterPhoneSignIn(
          user: user,
          phoneNumber: _phoneNumber,
          fullNameFromSignup: nameArg,
        );
      }
    }
  }

  // ─── Verify ─────────────────────────────────────────────────────────────────

  Future<void> _verifyOtp() async {
    final verificationId = _verificationId;
    if (verificationId == null || verificationId.isEmpty) {
      setState(
        () => _errorMessage = 'Session expired. Please go back and resend.',
      );
      return;
    }

    final otp = _otpControllers.map((c) => c.text).join();
    if (otp.length != _otpLength) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otp,
      );
      await _applyPhoneCredential(credential);

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (_isResetFlow) {
        Navigator.of(context).pushReplacementNamed(AppRouter.changePassword);
      } else {
        await LocalStorageService.instance.setIsLoggedIn(true);
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(AppRouter.homeOwnerInterface);
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _clearOtp();
      setState(() {
        _isLoading = false;
        _errorMessage = _otpErrorMessage(e.code);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Verification failed. Please try again.';
      });
    }
  }

  // ─── Resend ──────────────────────────────────────────────────────────────────

  Future<void> _resendOtp() async {
    final phone = _phoneNumber.isNotEmpty ? _phoneNumber : '';
    if (phone.isEmpty) return;

    _clearOtp();
    setState(() {
      _errorMessage = '';
      _isLoading = true;
    });

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          if (!mounted) return;
          try {
            await _applyPhoneCredential(credential);
            if (!mounted) return;
            setState(() => _isLoading = false);
            if (_isResetFlow) {
              Navigator.of(context).pushReplacementNamed(
                AppRouter.changePassword,
              );
            } else {
              await LocalStorageService.instance.setIsLoggedIn(true);
              if (!mounted) return;
              Navigator.of(context).pushReplacementNamed(
                AppRouter.homeOwnerInterface,
              );
            }
          } on FirebaseAuthException catch (e) {
            if (!mounted) return;
            setState(() {
              _isLoading = false;
              _errorMessage = _phoneLinkErrorMessage(e.code);
            });
          } catch (_) {
            if (!mounted) return;
            setState(() => _isLoading = false);
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _errorMessage = friendlyPhoneAuthVerificationMessage(e);
          });
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!mounted) return;
          setState(() {
            _verificationId = verificationId;
            _isLoading = false;
          });
          _startResendTimer();
        },
        codeAutoRetrievalTimeout: (_) {
          if (mounted) setState(() => _isLoading = false);
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not resend OTP. Please try again.';
      });
    }
  }

  // ─── Error messages ──────────────────────────────────────────────────────────

  String _otpErrorMessage(String code) {
    switch (code) {
      case 'invalid-verification-code':
        return 'Incorrect code. Please check and try again.';
      case 'session-expired':
        return 'The OTP has expired. Please resend.';
      case 'invalid-verification-id':
        return 'Session expired. Please go back and resend.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'no-current-user':
        return 'Session expired. Go back and sign in with Google or Apple again.';
      case 'credential-already-in-use':
        return 'This number is already on another account. Sign in with that account or use a different number.';
      case 'provider-already-linked':
        return 'This phone is already linked. Continue to the app or sign in again.';
      default:
        return 'Verification failed. Please try again.';
    }
  }

  String _phoneLinkErrorMessage(String code) => _otpErrorMessage(code);

  // ─── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final canConfirm =
        _otpControllers.every((c) => c.text.isNotEmpty) && !_isLoading;
    final maskedPhone = _phoneNumber.length > 5
        ? '${_phoneNumber.substring(0, _phoneNumber.length - 4)}****'
        : _phoneNumber;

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
        final bottomSafeInset = data.bottomOffset;
        final otpBoxSize = data.sr(48).clamp(40.0, 54.0);
        final buttonHeight = data.sy(44).clamp(38.0, 44.0);
        const buttonBottomGap = 10.0;
        final contentTopInset = data.sy(34).clamp(24.0, 44.0);
        final reservedBottomSpace =
            buttonHeight + buttonBottomGap + bottomSafeInset + data.sy(28);

        return GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SizedBox.expand(
            child: Stack(
              children: [
                SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: data.height - data.topOffset - bottomSafeInset,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        data.sx(16),
                        data.sy(12) + contentTopInset,
                        data.sx(16),
                        reservedBottomSpace,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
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
                          SizedBox(height: data.sy(24)),

                          // OTP boxes
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(_otpLength, (index) {
                              final filled =
                                  _otpControllers[index].text.isNotEmpty;
                              final hasError = _errorMessage.isNotEmpty;
                              return SizedBox(
                                width: otpBoxSize,
                                height: otpBoxSize,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(
                                      data.sr(8),
                                    ),
                                    border: Border.all(
                                      color: hasError
                                          ? const Color(0xFFFF6B6B)
                                          : filled
                                          ? const Color(0xFFCFD6D2)
                                          : const Color(0xFFE5E8EC),
                                      width: hasError ? 1.5 : 1.0,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: TextField(
                                    controller: _otpControllers[index],
                                    focusNode: _otpFocusNodes[index],
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    textInputAction: index == _otpLength - 1
                                        ? TextInputAction.done
                                        : TextInputAction.next,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(1),
                                    ],
                                    onChanged: (value) =>
                                        _onOtpChanged(index, value),
                                    style: TextStyle(
                                      color: const Color(0xFF3D444F),
                                      fontWeight: FontWeight.w600,
                                      fontSize: data.sp(20).clamp(16.0, 20.0),
                                    ),
                                    decoration: const InputDecoration(
                                      isCollapsed: true,
                                      border: InputBorder.none,
                                    ),
                                  ),
                                ),
                              );
                            }),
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
                  ),
                ),

                // Confirm button
                Positioned(
                  left: data.sx(16),
                  right: data.sx(16),
                  bottom: 0,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: buttonBottomGap),
                    child: SizedBox(
                      width: double.infinity,
                      height: buttonHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: canConfirm
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.5),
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
                                            ? const Color(0xFF1F242C)
                                            : const Color(0xFF8A9199),
                                        fontWeight: FontWeight.w600,
                                        fontSize: data.sp(14).clamp(12.0, 14.0),
                                      ),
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
  }
}
