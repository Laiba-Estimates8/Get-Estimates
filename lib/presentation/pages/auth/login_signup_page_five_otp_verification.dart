import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/auth/sign_up_flow.dart';
import 'package:app/core/auth/synthetic_auth_email.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
  static const _otpLength = 5;
  static const _initialResendSeconds = 30;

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
  bool _registering = false;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final controller in _otpControllers) {
      controller.dispose();
    }
    for (final node in _otpFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    _secondsRemaining = _initialResendSeconds;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining == 0) {
        timer.cancel();
        return;
      }
      setState(() {
        _secondsRemaining -= 1;
      });
    });
  }

  void _onResendTap() {
    for (final controller in _otpControllers) {
      controller.clear();
    }
    _otpFocusNodes.first.requestFocus();
    _startResendTimer();
  }

  String _signupErrorMessage(String code) {
    switch (code) {
      case 'weak-password':
        return 'Password is too weak (use at least 6 characters).';
      case 'invalid-email':
        return 'Invalid phone number format.';
      default:
        return 'Registration failed. Try again.';
    }
  }

  Future<void> _completeSignupRegistration() async {
    final flow = SignUpFlow.instance;
    final digits = flow.signUpPhoneDigits ?? '';
    final password = flow.signUpPassword ?? '';

    if (digits.length != 10 || password.length < 6) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Please go back and enter a valid 10-digit phone and password.',
            ),
          ),
        );
      }
      return;
    }

    setState(() => _registering = true);
    try {
      final email = syntheticEmailFromTenDigits(digits);
      if (email.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invalid phone number.')),
          );
        }
        return;
      }

      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final u = cred.user;
      if (u == null) return;

      final name = (flow.fullName?.trim().isNotEmpty ?? false)
          ? flow.fullName!.trim()
          : 'User';

      try {
        await u.updateDisplayName(name);
      } catch (_) {}

      await FirebaseFirestore.instance.collection('users').doc(u.uid).set({
        'fullName': name,
        'name': name,
        'phoneNumber': '+92$digits',
        'phone': '+92$digits',
        'role': flow.selectedRole?.name ?? 'homeOwner',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      flow.clearSignUpCredentials();

      final route = switch (flow.selectedRole) {
        UserRole.fabricator => AppRouter.fabricatorInterface,
        _ => AppRouter.homeOwnerInterface,
      };

      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(route, (route) => false);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      if (e.code == 'email-already-in-use') {
        flow.clearSignUpCredentials();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'This number is already registered. Sign in instead.',
            ),
          ),
        );
        Navigator.of(context).pushReplacementNamed(
          AppRouter.loginSignupSixSignIn,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_signupErrorMessage(e.code))),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not create account. Check connection.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _registering = false);
    }
  }

  void _onOtpChanged(int index, String value) {
    if (value.isNotEmpty && index < _otpLength - 1) {
      _otpFocusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _otpFocusNodes[index - 1].requestFocus();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    final isResetFlow =
        routeArgs is Map && routeArgs['flow'] == 'reset-password';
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
        final otpComplete = _otpControllers.every(
          (controller) => controller.text.isNotEmpty,
        );
        final canConfirm = otpComplete && !_registering;
        final bottomSafeInset = data.bottomOffset;
        final otpBoxSize = data.sr(52).clamp(42.0, 58.0);
        final buttonHeight = data.sy(44).clamp(38.0, 44.0);
        final buttonBottomGap = 10.0;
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
                          SizedBox(
                            width: data.sr(24).clamp(20.0, 24.0),
                            height: data.sr(24).clamp(20.0, 24.0),
                            child: DecoratedBox(
                              decoration: const BoxDecoration(
                                color: Color(0x33FFFFFF),
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                splashRadius: data.sr(16).clamp(12.0, 16.0),
                                icon: Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: data.sr(14).clamp(12.0, 14.0),
                                ),
                                onPressed: () {
                                  final navigator = Navigator.of(context);
                                  if (navigator.canPop()) {
                                    navigator.pop();
                                  } else {
                                    navigator.pushReplacementNamed(
                                      AppRouter.loginSignupFourPhoneNumber,
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                          SizedBox(height: data.sy(20)),
                          Text(
                            'Verify Your PIN',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: data.sp(28).clamp(20.0, 28.0),
                            ),
                          ),
                          SizedBox(height: data.sy(6)),
                          Text(
                            'Please enter the verification code sent to\nyour phone number',
                            style: TextStyle(
                              color: const Color(0xFFF4F6F5),
                              fontWeight: FontWeight.w400,
                              fontSize: data.sp(12).clamp(10.0, 12.0),
                              height: 1.3,
                            ),
                          ),
                          SizedBox(height: data.sy(18)),
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(_otpLength, (index) {
                                return Padding(
                                  padding: EdgeInsets.only(
                                    right: index == _otpLength - 1
                                        ? 0
                                        : data.sx(8).clamp(6.0, 10.0),
                                  ),
                                  child: SizedBox(
                                    width: otpBoxSize,
                                    height: otpBoxSize,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          data.sr(8),
                                        ),
                                        border: Border.all(
                                          color:
                                              _otpControllers[index]
                                                  .text
                                                  .isNotEmpty
                                              ? const Color(0xFFCFD6D2)
                                              : const Color(0xFFE5E8EC),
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
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          LengthLimitingTextInputFormatter(1),
                                        ],
                                        onChanged: (value) =>
                                            _onOtpChanged(index, value),
                                        style: TextStyle(
                                          color: const Color(0xFF3D444F),
                                          fontWeight: FontWeight.w600,
                                          fontSize: data
                                              .sp(20)
                                              .clamp(16.0, 20.0),
                                        ),
                                        decoration: const InputDecoration(
                                          isCollapsed: true,
                                          border: InputBorder.none,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                          SizedBox(height: data.sy(14).clamp(10.0, 16.0)),
                          Align(
                            alignment: Alignment.centerRight,
                            child: _secondsRemaining > 0
                                ? Text(
                                    'Expired after ${_secondsRemaining}s',
                                    style: TextStyle(
                                      color: const Color(0xFFE8ECEA),
                                      fontWeight: FontWeight.w400,
                                      fontSize: data.sp(9).clamp(8.0, 9.0),
                                    ),
                                  )
                                : TextButton(
                                    onPressed: _onResendTap,
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      'Resend',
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
                          color: otpComplete
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(data.sr(8)),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(data.sr(8)),
                            onTap: canConfirm
                                ? () {
                                    if (isResetFlow) {
                                      Navigator.of(
                                        context,
                                      ).pushReplacementNamed(
                                        AppRouter.changePassword,
                                      );
                                    } else {
                                      _completeSignupRegistration();
                                    }
                                  }
                                : null,
                            child: Center(
                              child: _registering
                                  ? SizedBox(
                                      width: data.sr(22).clamp(18.0, 22.0),
                                      height: data.sr(22).clamp(18.0, 22.0),
                                      child: const CircularProgressIndicator(
                                        color: Color(0xFF1F242C),
                                        strokeWidth: 2.2,
                                      ),
                                    )
                                  : Text(
                                      'Confirm',
                                      style: TextStyle(
                                        color: const Color(0xFF1F242C),
                                        fontWeight: FontWeight.w600,
                                        fontSize:
                                            data.sp(14).clamp(12.0, 14.0),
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
