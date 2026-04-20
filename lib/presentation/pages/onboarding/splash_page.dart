import 'package:app/app/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  void initState() {
    super.initState();
    debugPrint('[STARTUP_FLOW] SplashPage.initState: scheduling bootstrap');
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    try {
      await LocalStorageService.instance.ensureInitialized();
      if (!mounted) return;

      final storage = LocalStorageService.instance;
      final loggedIn = storage.isLoggedIn;
      final seenOnboarding = storage.hasSeenOnboarding;
      final quickSignIn = storage.quickSignInEnabled;

      debugPrint(
        '[STARTUP_FLOW] SplashPage._bootstrap: isLoggedIn=$loggedIn '
        'quickSignInEnabled=$quickSignIn hasSeenOnboarding=$seenOnboarding',
      );

      if (loggedIn && quickSignIn) {
        debugPrint(
          '[STARTUP_FLOW] Splash -> pushReplacementNamed(${AppRouter.loginSignupSixSignIn}) '
          '(Quick Sign-In)',
        );
        Navigator.of(context).pushReplacementNamed(
          AppRouter.loginSignupSixSignIn,
        );
        return;
      }

      if (loggedIn && !quickSignIn) {
        debugPrint(
          '[STARTUP_FLOW] Splash -> pushReplacementNamed(${AppRouter.homeOwnerInterface}) '
          '(session restore, no Quick Sign-In)',
        );
        Navigator.of(context).pushReplacementNamed(
          AppRouter.homeOwnerInterface,
        );
        return;
      }

      if (seenOnboarding) {
        debugPrint(
          '[STARTUP_FLOW] Splash -> pushReplacementNamed(${AppRouter.loginSignupOne})',
        );
        Navigator.of(context).pushReplacementNamed(AppRouter.loginSignupOne);
        return;
      }

      debugPrint(
        '[STARTUP_FLOW] Splash -> pushReplacementNamed(${AppRouter.onboardingTwo})',
      );
      Navigator.of(context).pushReplacementNamed(AppRouter.onboardingTwo);
    } catch (e, st) {
      debugPrint('[STARTUP_FLOW] SplashPage._bootstrap failed: $e');
      debugPrintStack(stackTrace: st);
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRouter.onboardingTwo);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: Colors.white,
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        return Center(
          child: SizedBox(
            width: data.sr(315).clamp(280.0, 330.0),
            height: data.sr(315).clamp(280.0, 330.0),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Image.asset(
                  'assets/images/Ellipse 12.png',
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.contain,
                ),
                SizedBox(
                  width: data.sx(118).clamp(104.0, 124.0),
                  height: data.sy(118).clamp(104.0, 124.0),
                  child: Image.asset(
                    'assets/images/logo_page1.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.primaryGrStart,
                          borderRadius: BorderRadius.circular(data.sr(16)),
                        ),
                        child: Center(
                          child: Text(
                            'ESTIMATES',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: data.sp(14).clamp(12.0, 14.0),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      );
                    },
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
