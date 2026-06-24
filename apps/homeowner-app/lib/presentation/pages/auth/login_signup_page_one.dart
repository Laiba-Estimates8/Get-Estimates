import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/navigation/route_to_frame_instrumentation.dart';
import 'package:app/core/auth/sign_up_flow.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/services/notification_service.dart';
import 'package:app/data/repositories/authentication_repository.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/app_message_popup.dart';
import 'package:app/presentation/widgets/legal_dialog.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:permission_handler/permission_handler.dart';

class LoginSignupPageOne extends StatefulWidget {
  const LoginSignupPageOne({super.key});

  @override
  State<LoginSignupPageOne> createState() => _LoginSignupPageOneState();
}

class _LoginSignupPageOneState extends State<LoginSignupPageOne> {
  final AuthenticationRepository _authRepository =
      AuthenticationRepository.instance;
  bool _isSocialLoading = false;

  @override
  void initState() {
    super.initState();
    logFirstFrameAfterPaint(runtimeType);
    debugPrint(
      "[STARTUP_FLOW] LoginSignupPageOne (Let's get started) initState",
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_requestAllPermissions());
      unawaited(_initializeNotifications());
    });
  }

  Future<void> _requestAllPermissions() async {
    final permissions = [
      Permission.camera,
      Permission.photos,
      Permission.locationWhenInUse,
    ];
    for (final permission in permissions) {
      try {
        final status = await permission.request();
        debugPrint(
          '[STARTUP_FLOW] LoginSignupPageOne $permission.request -> $status',
        );
      } catch (e, st) {
        debugPrint(
          '[STARTUP_FLOW] LoginSignupPageOne $permission error: $e',
        );
        debugPrintStack(stackTrace: st);
      }
    }
  }

  Future<void> _initializeNotifications() async {
    try {
      await NotificationService.instance.initialize();
    } catch (e, st) {
      debugPrint(
        "[STARTUP_FLOW] LoginSignupPageOne NotificationService.init failed: $e",
      );
      debugPrintStack(stackTrace: st);
    }
  }

  Future<void> _handleSocialSignIn(SocialAuthProvider provider) async {
    if (_isSocialLoading) return;
    setState(() => _isSocialLoading = true);
    try {
      final result = provider == SocialAuthProvider.google
          ? await _authRepository.signInWithGoogle()
          : await _authRepository.signInWithApple();

      if (result == null || !mounted) return;

      SignUpFlow.instance.setRole(UserRole.homeOwner);

      if (result.isNewUser) {
        // New user — collect phone number then verify OTP before entering app
        Navigator.of(context).pushReplacementNamed(
          AppRouter.loginSignupFourPhoneNumber,
          arguments: const {'flow': 'social-signup'},
        );
      } else {
        // Returning user — go straight to home
        await LocalStorageService.instance.setIsLoggedIn(true);
        if (!mounted) return;
        unawaited(FirestoreImagePrecache.warmGalleryForSignedInUser());
        Navigator.of(
          context,
        ).pushReplacementNamed(AppRouter.homeOwnerInterface);
      }
    } catch (e) {
      if (!mounted) return;
      await AppMessagePopup.show(
        context,
        message: _friendlyError(e.toString()),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isSocialLoading = false);
    }
  }

  String _friendlyError(String raw) {
    if (raw.contains('network')) {
      return 'No internet connection. Please try again.';
    }
    if (raw.contains('canceled') || raw.contains('cancelled')) {
      return 'Sign in was cancelled.';
    }
    if (raw.contains('account-exists')) {
      return 'An account already exists with this email.';
    }
    return 'Sign in failed. Please try again.';
  }

  void _showLegalDialog(BuildContext context, String title) =>
      showLegalDialog(context, title);

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _googleSvg = r'''
<svg width="200" height="200" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16"><g fill="none" fill-rule="evenodd" clip-rule="evenodd"><path fill="#F44336" d="M7.209 1.061c.725-.081 1.154-.081 1.933 0a6.57 6.57 0 0 1 3.65 1.82a100 100 0 0 0-1.986 1.93q-1.876-1.59-4.188-.734q-1.696.78-2.362 2.528a78 78 0 0 1-2.148-1.658a.26.26 0 0 0-.16-.027q1.683-3.245 5.26-3.86" opacity=".987"/><path fill="#FFC107" d="M1.946 4.92q.085-.013.161.027a78 78 0 0 0 2.148 1.658A7.6 7.6 0 0 0 4.04 7.99q.037.678.215 1.331L2 11.116Q.527 8.038 1.946 4.92" opacity=".997"/><path fill="#448AFF" d="M12.685 13.29a26 26 0 0 0-2.202-1.74q1.15-.812 1.396-2.228H8.122V6.713q3.25-.027 6.497.055q.616 3.345-1.423 6.032a7 7 0 0 1-.51.49" opacity=".999"/><path fill="#43A047" d="M4.255 9.322q1.23 3.057 4.51 2.854a3.94 3.94 0 0 0 1.718-.626q1.148.812 2.202 1.74a6.62 6.62 0 0 1-4.027 1.684a6.4 6.4 0 0 1-1.02 0Q3.82 14.524 2 11.116z" opacity=".993"/></g></svg>
''';
  static const _appleSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200" viewBox="0 0 24 24"><path fill="#000000" d="M19.741 8.819c-.117.09-2.198 1.244-2.198 3.81c0 2.968 2.647 4.019 2.727 4.045c-.013.064-.421 1.438-1.396 2.838c-.87 1.232-1.778 2.462-3.159 2.462s-1.737-.79-3.332-.79c-1.554 0-2.106.816-3.37.816c-1.263 0-2.145-1.14-3.159-2.54c-1.174-1.644-2.123-4.199-2.123-6.623c0-3.888 2.568-5.95 5.095-5.95c1.343 0 2.462.868 3.306.868c.802 0 2.053-.92 3.58-.92c.58 0 2.66.051 4.03 1.984m-4.753-3.63c.632-.739 1.078-1.763 1.078-2.787A2 2 0 0 0 16.029 2c-1.028.038-2.251.674-2.988 1.516c-.58.648-1.12 1.672-1.12 2.71c0 .156.027.312.039.362c.065.012.17.026.276.026c.922 0 2.082-.608 2.753-1.426"/></svg>
''';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        final useTabletPhotoFit = data.width >= 700;
        final isTabletLandscape = useTabletPhotoFit && data.width > data.height;
        final backgroundFit = BoxFit.cover;
        final backgroundAlignment = Alignment.center;
        final tabletHeroWidth = isTabletLandscape
            ? math.min(data.width * 0.38, 360.0)
            : math.min(data.width * 0.56, 440.0);
        final navBarHeight = MediaQuery.viewPaddingOf(context).bottom;
        final bottomSpacing = math.max(navBarHeight + 12.0, 24.0);
        final cardWidth = homeOwnerConstrainedContentWidth(
          data,
          phoneWidthFactor: 0.88,
          tabletWidthFactor: 0.42,
          minWidth: 320.0,
          maxWidth: 390.0,
        );
        final cardLeft = (data.width - cardWidth) / 2;
        final cardHeight = data.sy(390).clamp(280.0, 410.0);
        final minTop = useTabletPhotoFit
            ? (isTabletLandscape ? data.height * 0.45 : data.height * 0.52)
            : data.sy(290);
        final maxTop = math.max(
          minTop,
          data.height - data.topOffset - cardHeight - bottomSpacing,
        );
        final desiredCardTop = useTabletPhotoFit
            ? (isTabletLandscape ? data.height * 0.47 : data.height * 0.56)
            : data.sy(429);
        final cardTop = desiredCardTop.clamp(minTop, maxTop);

        return Stack(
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
              Positioned.fill(
                child: Image.asset(
                  'assets/images/ls_page_1_bg.png',
                  fit: backgroundFit,
                  alignment: backgroundAlignment,
                  errorBuilder: (context, error, stackTrace) {
                    return Image.asset(
                      'assets/images/ls_page_4_bg.png',
                      fit: backgroundFit,
                      alignment: backgroundAlignment,
                    );
                  },
                ),
              ),
            if (useTabletPhotoFit)
              Positioned.fill(
                child: Image.asset(
                  'assets/images/ls_page_1_overlay.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                ),
              )
            else
              Positioned.fill(
                child: Image.asset(
                  'assets/images/ls_page_1_overlay.png',
                  fit: backgroundFit,
                  alignment: backgroundAlignment,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(color: Colors.black.withValues(alpha: 0.28));
                  },
                ),
              ),
            if (useTabletPhotoFit)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.06),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.16),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (useTabletPhotoFit)
              Positioned(
                top: data.topOffset + (isTabletLandscape ? data.sy(8) : data.sy(20)),
                bottom: isTabletLandscape ? data.height * 0.22 : data.height * 0.26,
                left: (data.width - tabletHeroWidth) / 2,
                child: IgnorePointer(
                  child: SizedBox(
                    width: tabletHeroWidth,
                    child: Image.asset(
                      'assets/images/31923 1.png',
                      fit: BoxFit.contain,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.5558, 0.747],
                      colors: [
                        Colors.white.withValues(alpha: 0),
                        Colors.black.withValues(alpha: useTabletPhotoFit ? 0.34 : 1),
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
              top: cardTop,
              left: cardLeft,
              child: Container(
                width: cardWidth,
                height: cardHeight,
                padding: EdgeInsets.fromLTRB(
                  data.sx(16),
                  data.sy(12),
                  data.sx(16),
                  data.sy(14),
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurface
                      : const Color(0xFFF0F5F3),
                  borderRadius: BorderRadius.circular(data.sy(16)),
                  border: Border.all(
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFECEBF0),
                    width: 1,
                  ),
                  boxShadow: isDark
                      ? const []
                      : const [
                    BoxShadow(
                      color: Color(0x0D000000),
                      blurRadius: 10,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              "Let's get started!",
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: data.sy(30).clamp(18.0, 30.0),
                                height: 1.15,
                                color: isDark
                                    ? AppColors.darkText
                                    : const Color(0xFF252233),
                              ),
                            ),
                            SizedBox(height: data.sy(4).clamp(2.0, 6.0)),
                            Text(
                              'Select to login with your account or create one',
                              style: TextStyle(
                                fontWeight: FontWeight.w400,
                                fontSize: data.sy(14).clamp(11.0, 16.0),
                                color: isDark
                                    ? AppColors.darkMutedText
                                    : const Color(0xFF7B7B86),
                              ),
                            ),
                            SizedBox(height: data.sy(8).clamp(6.0, 10.0)),
                            SizedBox(
                              height: data.sy(50).clamp(44.0, 50.0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      Color(0xFF4C8F70),
                                      Color(0xFF3A7057),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    data.sy(25),
                                  ),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () {
                                      debugPrint(
                                        '[STARTUP_FLOW] LoginSignupPageOne Sign Up -> '
                                        'pushReplacementNamed(${AppRouter.loginSignupThreeSignUpForm})',
                                      );
                                      SignUpFlow.instance.setRole(
                                        UserRole.homeOwner,
                                      );
                                      Navigator.of(
                                        context,
                                      ).pushReplacementNamed(
                                        AppRouter.loginSignupThreeSignUpForm,
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(
                                      data.sy(25),
                                    ),
                                    child: Center(
                                      child: Text(
                                        'Sign Up',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                          fontSize: data
                                              .sy(16)
                                              .clamp(14.0, 18.0),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: data.sy(7).clamp(5.0, 9.0)),
                            SizedBox(
                              height: data.sy(50).clamp(44.0, 50.0),
                              child: OutlinedButton(
                                onPressed: () {
                                  debugPrint(
                                    '[STARTUP_FLOW] LoginSignupPageOne Sign In -> '
                                    'pushReplacementNamed(${AppRouter.loginSignupSixSignIn})',
                                  );
                                  Navigator.of(context).pushReplacementNamed(
                                    AppRouter.loginSignupSixSignIn,
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: isDark
                                      ? Colors.white
                                      : const Color(0xFFF7F7F7),
                                  side: BorderSide(
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFFD2D2DA),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      data.sy(25),
                                    ),
                                  ),
                                ),
                                child: Text(
                                  'Sign In',
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.black
                                        : const Color(0xFF252233),
                                    fontWeight: FontWeight.w500,
                                    fontSize: data.sy(16).clamp(14.0, 18.0),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: data.sy(7).clamp(5.0, 9.0)),
                            Center(
                              child: Text(
                                'Or continue with',
                                style: TextStyle(
                                  fontWeight: FontWeight.w400,
                                  fontSize: data.sy(14).clamp(10.0, 14.0),
                                  color: isDark
                                      ? AppColors.darkMutedText
                                      : const Color(0xFF7B7B86),
                                ),
                              ),
                            ),
                            SizedBox(height: data.sy(7).clamp(5.0, 9.0)),
                            Row(
                              children: [
                                _SocialButton(
                                  icon: _isSocialLoading
                                      ? SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: const Color(0xFF4C8F70),
                                          ),
                                        )
                                      : SvgPicture.string(
                                          _googleSvg,
                                          width: 18,
                                          height: 18,
                                        ),
                                  data: data,
                                  onPressed: _isSocialLoading
                                      ? null
                                      : () => _handleSocialSignIn(
                                          SocialAuthProvider.google,
                                        ),
                                ),
                                SizedBox(width: data.sx(10)),
                                _SocialButton(
                                  icon: SvgPicture.string(
                                    _appleSvg,
                                    width: 18,
                                    height: 18,
                                  ),
                                  data: data,
                                  onPressed: _isSocialLoading
                                      ? null
                                      : () => _handleSocialSignIn(
                                          SocialAuthProvider.apple,
                                        ),
                                ),
                              ],
                            ),
                            SizedBox(height: data.sy(6).clamp(4.0, 8.0)),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: data.sx(4),
                              ),
                              child: Text.rich(
                                TextSpan(
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.darkMutedText
                                        : const Color(0xFF7B7B86),
                                    fontWeight: FontWeight.w400,
                                    fontSize: data.sy(12).clamp(9.5, 12.5),
                                    height: 1.25,
                                  ),
                                  children: [
                                    const TextSpan(
                                      text:
                                          'By tapping continue with Apple, Facebook, Google, you agree with our ',
                                    ),
                                    TextSpan(
                                      text: 'Terms Conditions',
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.darkText
                                            : const Color(0xFF252233),
                                        decoration: TextDecoration.underline,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      recognizer: TapGestureRecognizer()
                                        ..onTap = () => _showLegalDialog(
                                          context,
                                          'Terms Conditions',
                                        ),
                                    ),
                                    const TextSpan(text: ' and '),
                                    TextSpan(
                                      text: 'Privacy Policy',
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.darkText
                                            : const Color(0xFF252233),
                                        decoration: TextDecoration.underline,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      recognizer: TapGestureRecognizer()
                                        ..onTap = () => _showLegalDialog(
                                          context,
                                          'Privacy Policy',
                                        ),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                                softWrap: true,
                              ),
                            ),
                            SizedBox(height: data.sy(10).clamp(8.0, 14.0)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.icon, required this.data, this.onPressed});

  final Widget icon;
  final ResponsivePageData data;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: SizedBox(
        height: data.sy(40),
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: isDark ? Colors.white : const Color(0xFFF7F7F7),
            side: BorderSide(
              color: onPressed == null
                  ? (isDark
                            ? AppColors.darkBorder
                            : const Color(0xFFD2D2DA))
                        .withValues(alpha: 0.5)
                  : isDark
                  ? AppColors.darkBorder
                  : const Color(0xFFD2D2DA),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(data.sy(20)),
            ),
            padding: EdgeInsets.zero,
          ),
          child: icon,
        ),
      ),
    );
  }
}
