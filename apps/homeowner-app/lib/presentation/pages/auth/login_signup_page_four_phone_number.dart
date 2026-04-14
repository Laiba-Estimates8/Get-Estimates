import 'package:app/app/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/auth/phone_signup_profile_sync.dart';
import 'package:app/core/auth/sign_up_flow.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LoginSignupPageFourPhoneNumber extends StatefulWidget {
  const LoginSignupPageFourPhoneNumber({super.key});

  @override
  State<LoginSignupPageFourPhoneNumber> createState() =>
      _LoginSignupPageFourPhoneNumberState();
}

class _LoginSignupPageFourPhoneNumberState
    extends State<LoginSignupPageFourPhoneNumber> {
  final TextEditingController _phoneController = TextEditingController();
  final _phoneFormatter = _PakistanPhoneFormatter();

  bool _agreed = false;
  bool _isLoading = false;
  String _flowKind = '';
  bool _routeArgsRead = false;

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeArgsRead) return;
    _routeArgsRead = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    _flowKind = args is Map ? (args['flow'] as String?) ?? '' : '';
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  String get _rawDigits => _phoneController.text.replaceAll(RegExp(r'\D'), '');

  bool get _canSend => _rawDigits.length == 10 && _agreed && !_isLoading;

  Future<void> _sendOtp() async {
    if (!_canSend) return;

    final phoneNumber = '+92$_rawDigits';
    SignUpFlow.instance.setPhone(phoneNumber);

    setState(() => _isLoading = true);
    FocusScope.of(context).unfocus();

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Android instant/auto verification
          if (!mounted) return;
          try {
            final signupName = SignUpFlow.instance.fullName?.trim() ?? '';
            final nameArg = signupName.isNotEmpty ? signupName : null;
            if (_flowKind == 'social-signup') {
              final user = FirebaseAuth.instance.currentUser;
              if (user != null) {
                await user.linkWithCredential(credential);
                final u = FirebaseAuth.instance.currentUser ?? user;
                await mergeUserDocAfterPhoneSignIn(
                  user: u,
                  phoneNumber: phoneNumber,
                  fullNameFromSignup: nameArg,
                );
              } else {
                await FirebaseAuth.instance.signInWithCredential(credential);
                final u = FirebaseAuth.instance.currentUser;
                if (u != null) {
                  await mergeUserDocAfterPhoneSignIn(
                    user: u,
                    phoneNumber: phoneNumber,
                    fullNameFromSignup: nameArg,
                  );
                }
              }
            } else {
              await FirebaseAuth.instance.signInWithCredential(credential);
              final u = FirebaseAuth.instance.currentUser;
              if (u != null) {
                await mergeUserDocAfterPhoneSignIn(
                  user: u,
                  phoneNumber: phoneNumber,
                  fullNameFromSignup: nameArg,
                );
              }
            }
            if (!mounted) return;
            setState(() => _isLoading = false);
            await _navigateAfterAutoVerification();
          } catch (_) {
            if (!mounted) return;
            setState(() => _isLoading = false);
            _showError(
              'Automatic verification failed. Enter the OTP manually.',
            );
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          setState(() => _isLoading = false);
          _showError(_friendlyError(e.code, e.message));
        },
        codeSent: (String verificationId, int? resendToken) {
          if (!mounted) return;
          setState(() => _isLoading = false);
          Navigator.of(context).pushReplacementNamed(
            AppRouter.loginSignupFiveOtpVerification,
            arguments: {
              'verificationId': verificationId,
              'phoneNumber': phoneNumber,
              if (_flowKind.isNotEmpty) 'flow': _flowKind,
              'fullName': SignUpFlow.instance.fullName ?? '',
            },
          );
        },
        codeAutoRetrievalTimeout: (_) {
          if (mounted) setState(() => _isLoading = false);
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError('Something went wrong. Please try again.');
    }
  }

  Future<void> _navigateAfterAutoVerification() async {
    // Auto-verified — determine destination by flow
    if (_flowKind == 'reset-password') {
      Navigator.of(context).pushReplacementNamed(AppRouter.changePassword);
    } else {
      await LocalStorageService.instance.setIsLoggedIn(true);
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRouter.homeOwnerInterface);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFD9534F),
      ),
    );
  }

  String _friendlyError(String code, [String? message]) {
    switch (code) {
      case 'invalid-phone-number':
        return 'The phone number entered is invalid.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'quota-exceeded':
        return 'SMS quota exceeded. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      case 'missing-phone-number':
        return 'Please enter a phone number.';
      case 'operation-not-allowed':
        return 'Phone sign-in is not enabled. Enable it in Firebase Console → Authentication → Sign-in method.';
      case 'app-not-authorized':
        return 'App not authorized. Add the debug SHA-1 fingerprint to your Firebase project.';
      case 'captcha-check-failed':
        return 'Security check failed. Please try again.';
      case 'missing-app-credential':
        return 'App credential missing. Check google-services.json configuration.';
      case 'user-disabled':
        return 'This account has been disabled.';
      default:
        // Show actual code in message so we can diagnose unfamiliar errors
        final detail = message != null && message.isNotEmpty ? message : code;
        return 'Error: $detail';
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullName = (SignUpFlow.instance.fullName?.trim().isNotEmpty ?? false)
        ? SignUpFlow.instance.fullName!.trim()
        : 'User';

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
        final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
        final defaultCardTop = data.sy(327);
        final adjustedCardTop = (defaultCardTop - (keyboardInset * 0.7)).clamp(
          data.sy(120),
          defaultCardTop,
        );

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _goBack(context);
          },
          child: Stack(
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
              // Back button
              Positioned(
                top: data.sy(54).clamp(44.0, 60.0),
                left: data.sx(20),
                child: SafeArea(
                  bottom: false,
                  child: GestureDetector(
                    onTap: () => _goBack(context),
                    child: Container(
                      width: data.sr(34).clamp(30.0, 36.0),
                      height: data.sr(34).clamp(30.0, 36.0),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(data.sr(10)),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: data.sr(15).clamp(13.0, 16.0),
                      ),
                    ),
                  ),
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
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(data.sr(12)),
                    boxShadow: const [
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
                          color: const Color(0xFF9EA1AB),
                          fontWeight: FontWeight.w400,
                          fontSize: data.sp(13).clamp(10.0, 13.0),
                        ),
                      ),
                      SizedBox(height: data.sy(4)),
                      Text(
                        'Verification to access',
                        style: TextStyle(
                          color: const Color(0xFF4A4A4A),
                          fontWeight: FontWeight.w600,
                          fontSize: data.sp(22).clamp(16.0, 22.0),
                          height: 1.12,
                        ),
                      ),
                      SizedBox(height: data.sy(14)),
                      Text(
                        'Phone number',
                        style: TextStyle(
                          color: const Color(0xFF303D57),
                          fontWeight: FontWeight.w600,
                          fontSize: data.sp(16).clamp(12.0, 16.0),
                        ),
                      ),
                      SizedBox(height: data.sy(8)),
                      Container(
                        height: data.sy(42).clamp(38.0, 42.0),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFCDD2DB)),
                          borderRadius: BorderRadius.circular(data.sr(8)),
                        ),
                        child: Row(
                          children: [
                            Padding(
                              padding: EdgeInsets.only(left: data.sx(12)),
                              child: Text(
                                '+92',
                                style: TextStyle(
                                  color: const Color(0xFF303D57),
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
                              color: const Color(0xFFE4E7EC),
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
                                  color: const Color(0xFF303D57),
                                  fontWeight: FontWeight.w400,
                                  fontSize: data.sp(15).clamp(11.0, 15.0),
                                  height: 1.0,
                                ),
                                decoration: InputDecoration(
                                  isDense: true,
                                  isCollapsed: true,
                                  hintText: '000-0000-000',
                                  hintStyle: TextStyle(
                                    color: const Color(0xFFC1C6D1),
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
                              color: const Color(0xFFA9AFBB),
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
                              onTap: _canSend ? _sendOtp : null,
                              child: Center(
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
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
    // pushReplacementNamed clears the stack, so navigate explicitly
    if (_flowKind == 'social-signup') {
      nav.pushReplacementNamed(AppRouter.loginSignupOne);
    } else {
      nav.pushReplacementNamed(AppRouter.loginSignupThreeSignUpForm);
    }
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
