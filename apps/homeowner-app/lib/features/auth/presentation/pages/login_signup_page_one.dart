import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/navigation/route_to_frame_instrumentation.dart';
import 'package:app/features/auth/application/models/sign_up_flow.dart';
import 'package:app/features/auth/data/support/homeowner_auth_notification_initializer.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/legal_dialog.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class LoginSignupPageOne extends StatefulWidget {
  const LoginSignupPageOne({super.key});

  @override
  State<LoginSignupPageOne> createState() => _LoginSignupPageOneState();
}

class _LoginSignupPageOneState extends State<LoginSignupPageOne> {
  @override
  void initState() {
    super.initState();
    logFirstFrameAfterPaint(runtimeType);
    HomeownerLogger.info('startup_login_signup_entry_visible', {
      'feature': 'startup',
      'route': 'login_signup_one',
      'traceId': HomeownerLogger.ensureTraceId('startup'),
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initializeNotifications());
    });
  }

  Future<void> _initializeNotifications() async {
    final startedAt = DateTime.now();
    try {
      HomeownerLogger.repositoryLoadStart(
        feature: 'notifications',
        route: 'login_signup_one',
        operation: 'initializeNotificationsFromStartupEntry',
        traceId: HomeownerLogger.ensureTraceId('notify'),
      );
      await HomeownerAuthNotificationInitializer.instance.initialize();
      HomeownerLogger.repositoryLoadSuccess(
        feature: 'notifications',
        route: 'login_signup_one',
        operation: 'initializeNotificationsFromStartupEntry',
        traceId: HomeownerLogger.ensureTraceId('notify'),
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
      );
    } catch (e, st) {
      HomeownerLogger.repositoryLoadError(
        feature: 'notifications',
        route: 'login_signup_one',
        operation: 'initializeNotificationsFromStartupEntry',
        traceId: HomeownerLogger.ensureTraceId('notify'),
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: e,
        stackTrace: st,
      );
    }
  }

  void _showLegalDialog(BuildContext context, String title) =>
      showLegalDialog(context, title);

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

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
                    return Container(
                      color: Colors.black.withValues(alpha: 0.28),
                    );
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
                top:
                    data.topOffset +
                    (isTabletLandscape ? data.sy(8) : data.sy(20)),
                bottom: isTabletLandscape
                    ? data.height * 0.22
                    : data.height * 0.26,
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
                        Colors.black.withValues(
                          alpha: useTabletPhotoFit ? 0.34 : 1,
                        ),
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
                                      HomeownerLogger.uiAction(
                                        'auth_signup_route_selected',
                                        {
                                          'feature': 'auth',
                                          'route': 'login_signup_one',
                                          'traceId':
                                              HomeownerLogger.ensureTraceId(
                                                'auth',
                                              ),
                                          'toRoute': AppRouter
                                              .loginSignupThreeSignUpForm,
                                        },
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
                                  HomeownerLogger.uiAction(
                                    'auth_signin_route_selected',
                                    {
                                      'feature': 'auth',
                                      'route': 'login_signup_one',
                                      'traceId': HomeownerLogger.ensureTraceId(
                                        'auth',
                                      ),
                                      'toRoute': AppRouter.loginSignupSixSignIn,
                                    },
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
                            SizedBox(height: data.sy(12).clamp(10.0, 16.0)),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: data.sx(14),
                                vertical: data.sy(10),
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.06)
                                    : const Color(0xFFF7FAF8),
                                borderRadius: BorderRadius.circular(
                                  data.sy(14),
                                ),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : const Color(0xFFE2E8E4),
                                ),
                              ),
                              child: Text(
                                'Use your phone number to sign up or sign in. We will verify it with a one-time OTP.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: data.sy(12).clamp(10.0, 12.0),
                                  height: 1.3,
                                  color: isDark
                                      ? AppColors.darkMutedText
                                      : const Color(0xFF7B7B86),
                                ),
                              ),
                            ),
                            SizedBox(height: data.sy(8).clamp(6.0, 10.0)),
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
                                          'By continuing with phone OTP, you agree with our ',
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
