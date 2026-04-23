import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/auth/sign_up_flow.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/home_owner/home_owner_notification_navigation.dart';
import 'package:app/core/auth/biometric_auth_service.dart';
import 'package:app/presentation/widgets/legal_dialog.dart';
import 'package:app/presentation/widgets/app_success_feedback.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

class LoginSignupPageSixSignIn extends StatefulWidget {
  const LoginSignupPageSixSignIn({super.key});

  @override
  State<LoginSignupPageSixSignIn> createState() =>
      _LoginSignupPageSixSignInState();
}

class _LoginSignupPageSixSignInState extends State<LoginSignupPageSixSignIn> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _phoneFormatter = _PakistanPhoneFormatter();
  bool _obscurePassword = true;
  bool _hasAcceptedTerms = true;
  bool _isLoading = false;
  bool _hasSubmitted = false;
  /// Set when Firebase sign-in fails; cleared when user edits fields or retries.
  String? _signInAuthError;

  String get _rawPhone =>
      _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
  bool get _phoneHasError => _hasSubmitted && _rawPhone.length < 10;
  bool get _passwordHasError =>
      _hasSubmitted && _passwordController.text.isEmpty;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkQuickSignIn();
    });
  }

  Future<void> _checkQuickSignIn() async {
    final biometricAuth = BiometricAuthService.instance;
    final isSetup = await biometricAuth.hasSetupQuickSignIn();
    if (isSetup && mounted) {
      final credentials = await biometricAuth.performQuickSignIn();
      if (credentials != null && mounted) {
        _phoneController.text = credentials['phone'] ?? '';
        _passwordController.text = credentials['password'] ?? '';
        _doSignIn();
      }
    }
  }

  void _showLegalDialog(String title) => showLegalDialog(context, title);

  Future<void> _doSignIn() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _hasSubmitted = true;
      _signInAuthError = null;
    });

    if (_rawPhone.length < 10 || _passwordController.text.isEmpty) return;
    if (!_hasAcceptedTerms) return;

    setState(() => _isLoading = true);
    try {
      final email = '92$_rawPhone@getestimates.app';
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: _passwordController.text,
      );
      if (!mounted) return;
      
      // Check if Biometrics can be set up
      final biometricAuth = BiometricAuthService.instance;
      final canAuth = await biometricAuth.canAuthenticate();
      final hasSetup = await biometricAuth.hasSetupQuickSignIn();
      
      if (canAuth && !hasSetup && mounted) {
        final biometricType = await biometricAuth.getBiometricTypeLabel();
        if (!mounted) return;
        final shouldEnable = await showDialog<bool>(
          context: context,
          builder: (ctx) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      icon: const Icon(Icons.close_rounded),
                      color: const Color(0xFF6B7280),
                      tooltip: 'Not now',
                      onPressed: () => Navigator.of(ctx).pop(false),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 64,
                          child: Image.asset(
                            'assets/images/ls_page_3_logo.png',
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(
                                Icons.shield_rounded,
                                size: 48,
                                color: Theme.of(context).colorScheme.primary,
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Enable Quick Sign-In',
                          textAlign: TextAlign.center,
                          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Would you like to enable Quick Sign-In using your $biometricType?',
                          textAlign: TextAlign.center,
                          style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                                color: const Color(0xFF6B7280),
                              ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF4C8F70),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: const Text('Enable'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        
        if (shouldEnable == true) {
          final success = await biometricAuth.setupQuickSignIn(_rawPhone, _passwordController.text);
          if (success && mounted) {
            await AppSuccessFeedback.show(
              context,
              'Quick Sign-In enabled successfully!',
            );
          }
        }
      }

      await _ensureQuickSignInSetupNotification();

      if (!mounted) return;
      await LocalStorageService.instance.setIsLoggedIn(true);
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(_routeForSelectedRole());
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _signInAuthError = _messageForFirebaseAuthCode(e.code);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _signInAuthError = 'Something went wrong. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _ensureQuickSignInSetupNotification() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    switch (SignUpFlow.instance.selectedRole) {
      case UserRole.fabricator:
        return;
      case UserRole.architect:
      case UserRole.homeOwner:
      case null:
        break;
    }

    final biometricAuth = BiometricAuthService.instance;
    if (await biometricAuth.hasSetupQuickSignIn()) return;
    if (!await biometricAuth.canAuthenticate()) return;

    try {
      final ref = FirebaseFirestore.instance
          .collection('notifications')
          .doc('${user.uid}_quick_sign_in_setup');
      final existing = await ref.get();
      if (existing.exists) return;

      await ref.set({
        'targetUserId': user.uid,
        'title': 'Set up Quick Sign-In',
        'message':
            'Sign in faster with fingerprint or face recognition. Open Profile and enable Quick Sign-In.',
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
        'type': 'info',
        kHomeOwnerNotificationAction: kNotificationActionQuickSignInSetup,
      });
    } catch (e) {
      debugPrint('Quick sign-in notification: $e');
    }
  }

  String _messageForFirebaseAuthCode(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found for this phone number.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-credential':
        return 'Invalid phone number or password.';
      case 'invalid-email':
        return 'Invalid phone number format.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      default:
        return 'Sign in failed. Please try again.';
    }
  }

  String _routeForSelectedRole() {
    switch (SignUpFlow.instance.selectedRole) {
      case UserRole.fabricator:
        return AppRouter.fabricatorInterface;
      case UserRole.architect:
      case UserRole.homeOwner:
      case null:
        return AppRouter.homeOwnerInterface;
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      builder: (context, data) {
        final canLogin = _hasAcceptedTerms && !_isLoading;
        final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
        final navBarHeight = MediaQuery.viewPaddingOf(context).bottom;
        // Move content up by the full keyboard height so the sign-in card stays visible.
        final keyboardShift = keyboardInset;
        final topBlockTop = (data.sy(89) - (keyboardShift * 0.55)).clamp(
          8.0,
          98.0,
        );
        final topBlockHeight = data.sy(190).clamp(150.0, 190.0);
        final desiredCardHeight = data.sy(380).clamp(325.0, 420.0);
        final cardTopMin = topBlockTop + topBlockHeight + data.sy(16);
        final cardBottomGap = math.max(navBarHeight + 16.0, 28.0);
        final cardHeight = data.fitHeight(
          preferredHeight: desiredCardHeight,
          top: cardTopMin,
          minHeight: 260.0,
          bottomSpacing: cardBottomGap,
        );
        final cardTop = data.fitTop(
          preferredTop: data.sy(498) - keyboardShift,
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
              // Back button — top left (icon only, no border / background)
              Positioned(
                top: data.sy(54).clamp(44.0, 60.0),
                left: data.sx(20),
                child: SafeArea(
                  bottom: false,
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
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                top: topBlockTop,
                left: data.sx(32),
                child: SizedBox(
                  width: data.sx(311),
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
                                Icons.shield_rounded,
                                color: Colors.white,
                                size: data.sr(30).clamp(22.0, 30.0),
                              ),
                            );
                          },
                        ),
                      ),
                      SizedBox(height: data.sy(15)),
                      Text(
                        'Login to Estimates',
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
                        'Please enter your details to Log in and\naccess to your dashboard.',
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
                left: data.sx(10),
                child: Container(
                  width: data.sx(353),
                  height: cardHeight,
                  padding: EdgeInsets.fromLTRB(
                    data.sx(21),
                    data.sy(10),
                    data.sx(21),
                    data.sy(10),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFD7D7D7)),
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
                                        color: const Color(0xFF999999),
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
                                  _SignInInputField(
                                    data: data,
                                    label: 'Phone Number',
                                    hint: '300-0000-000',
                                    controller: _phoneController,
                                    prefixText: '+92',
                                    prefixIcon: null,
                                    keyboardType: TextInputType.phone,
                                    isError:
                                        _phoneHasError || _signInAuthError != null,
                                    inputFormatters: <TextInputFormatter>[
                                      FilteringTextInputFormatter.digitsOnly,
                                      _phoneFormatter,
                                    ],
                                    onChanged: (_) => setState(() {
                                      _signInAuthError = null;
                                    }),
                                  ),
                                  if (_phoneHasError) ...[
                                    SizedBox(
                                      height: data.sy(4).clamp(3.0, 5.0),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.only(
                                        left: data.sx(2),
                                      ),
                                      child: Text(
                                        'Please enter a valid phone number.',
                                        style: TextStyle(
                                          color: const Color(0xFFD13E3E),
                                          fontSize: data
                                              .sy(11)
                                              .clamp(9.0, 11.0),
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ],
                                  SizedBox(
                                    height: data.sy(16).clamp(12.0, 20.0),
                                  ),
                                  _SignInInputField(
                                    data: data,
                                    label: 'Password',
                                    hint: 'Password',
                                    controller: _passwordController,
                                    prefixIcon: null,
                                    prefixSvg: _SignInInputField.passwordSvg,
                                    obscureText: _obscurePassword,
                                    isError: _passwordHasError ||
                                        _signInAuthError != null,
                                    obscuringCharacter: '*',
                                    suffixIcon: _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    onSuffixTap: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                    onChanged: (_) => setState(() {
                                      _signInAuthError = null;
                                    }),
                                  ),
                                  if (_passwordHasError) ...[
                                    SizedBox(
                                      height: data.sy(4).clamp(3.0, 5.0),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.only(
                                        left: data.sx(2),
                                      ),
                                      child: Text(
                                        'Password is required.',
                                        style: TextStyle(
                                          color: const Color(0xFFD13E3E),
                                          fontSize: data
                                              .sy(11)
                                              .clamp(9.0, 11.0),
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (_signInAuthError != null) ...[
                                    SizedBox(
                                      height: data.sy(6).clamp(4.0, 8.0),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.only(
                                        left: data.sx(2),
                                      ),
                                      child: Text(
                                        _signInAuthError!,
                                        style: TextStyle(
                                          color: const Color(0xFFD13E3E),
                                          fontSize: data
                                              .sy(11)
                                              .clamp(9.0, 11.0),
                                          fontWeight: FontWeight.w400,
                                        ),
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
                                              color: const Color(0xFF090A0A),
                                              fontWeight: FontWeight.w400,
                                              fontSize: data
                                                  .sy(12)
                                                  .clamp(10.0, 12.0),
                                              height: 16 / 12,
                                            ),
                                            children: [
                                              const TextSpan(
                                                text:
                                                    'By continuing, you agree to our ',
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
                          SizedBox(
                            width: constraints.maxWidth,
                            height: data.sy(50).clamp(44.0, 50.0),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: canLogin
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
                                  onTap: canLogin ? _doSignIn : null,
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
                                            'Log in',
                                            style: TextStyle(
                                              color: canLogin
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
                          SizedBox(height: data.sy(16).clamp(10.0, 16.0)),
                          GestureDetector(
                            onTap: () {
                              Navigator.of(
                                context,
                              ).pushNamed(AppRouter.resetPassword);
                            },
                            child: Text(
                              'Forgot password?',
                              style: TextStyle(
                                color: const Color(0xFF2F7C5C),
                                fontWeight: FontWeight.w600,
                                fontSize: data.sy(12).clamp(10.0, 12.0),
                                height: 16 / 12,
                                decoration: TextDecoration.underline,
                                decorationColor: const Color(0xFF2F7C5C),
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
          ), // Stack
        ); // PopScope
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
          color: const Color(0x1A7A8391),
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

class _SignInInputField extends StatelessWidget {
  const _SignInInputField({
    required this.data,
    required this.label,
    required this.hint,
    required this.controller,
    this.prefixText,
    this.prefixSvg,
    this.prefixIcon,
    this.suffixIcon,
    this.onSuffixTap,
    this.keyboardType,
    this.inputFormatters,
    this.obscureText = false,
    this.obscuringCharacter = '•',
    this.isError = false,
    this.onChanged,
  });

  final ResponsivePageData data;
  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData? prefixIcon;
  final String? prefixText;
  final String? prefixSvg;
  final IconData? suffixIcon;
  final VoidCallback? onSuffixTap;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final String obscuringCharacter;
  final bool isError;
  final ValueChanged<String>? onChanged;

  static const passwordSvg =
      '''<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200" viewBox="0 0 24 24"><path fill="#979797" d="m10.758 11.828l7.849-7.849l1.414 1.414l-1.414 1.414l2.474 2.475l-1.414 1.415l-2.475-2.475l-1.414 1.414l2.121 2.121l-1.414 1.414l-2.121-2.12l-2.192 2.191a5.002 5.002 0 0 1-7.708 6.293a5 5 0 0 1 6.294-7.707Zm-.637 6.293A3 3 0 1 0 5.88 13.88a3 3 0 0 0 4.242 4.242Z"/></svg>''';

  @override
  Widget build(BuildContext context) {
    final borderColor = isError
        ? const Color(0xFFD13E3E)
        : const Color(0xFFD7D7D7);
    return SizedBox(
      width: data.sx(311),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isError
                  ? const Color(0xFFD13E3E)
                  : const Color(0xFF1F1F39),
              fontWeight: FontWeight.w600,
              fontSize: data.sy(12).clamp(10.0, 12.0),
              height: 16 / 12,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Row(
            children: [
              if (prefixText != null) ...[
                Text(
                  prefixText!,
                  style: TextStyle(
                    color: const Color(0xFF646464),
                    fontWeight: FontWeight.w500,
                    fontSize: data.sy(14).clamp(12.0, 14.0),
                    height: 24 / 14,
                  ),
                ),
                SizedBox(width: data.sx(8)),
                Icon(
                  Icons.keyboard_arrow_down,
                  color: const Color(0xFF8C93A1),
                  size: data.sy(16).clamp(12.0, 16.0),
                ),
                SizedBox(width: data.sx(8)),
                Container(
                  width: 1,
                  height: data.sy(18),
                  color: const Color(0xFFD7D7D7),
                ),
              ] else if (prefixSvg != null)
                SizedBox(
                  width: data.sy(16).clamp(12.0, 16.0),
                  height: data.sy(16).clamp(12.0, 16.0),
                  child: SvgPicture.string(prefixSvg!, fit: BoxFit.contain),
                )
              else if (prefixIcon != null)
                Icon(
                  prefixIcon,
                  size: data.sy(16).clamp(12.0, 16.0),
                  color: const Color(0xFFA2A8B7),
                ),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  inputFormatters: inputFormatters,
                  obscureText: obscureText,
                  obscuringCharacter: obscuringCharacter,
                  onChanged: onChanged,
                  style: TextStyle(
                    color: const Color(0xFF646464),
                    fontWeight: FontWeight.w400,
                    fontSize: data.sy(14).clamp(12.0, 14.0),
                    height: 24 / 14,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: hint.isEmpty ? null : hint,
                    hintStyle: TextStyle(
                      color: isError
                          ? const Color(0xFFD13E3E).withValues(alpha: 0.85)
                          : const Color(0xFF646464),
                      fontWeight: FontWeight.w400,
                      fontSize: data.sy(14).clamp(12.0, 14.0),
                      height: 24 / 14,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              if (suffixIcon != null && onSuffixTap != null)
                IconButton(
                  onPressed: onSuffixTap,
                  style: IconButton.styleFrom(
                    padding: EdgeInsets.all(data.sx(8)),
                    minimumSize: const Size(44, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    suffixIcon,
                    color: const Color(0xFFA2A8B7),
                    size: data.sy(22).clamp(18.0, 22.0),
                  ),
                ),
            ],
          ),
          SizedBox(height: data.sy(6)),
          Divider(height: 1, thickness: 1, color: borderColor),
        ],
      ),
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
