import 'package:app/app/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:flutter/material.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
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
        Navigator.of(
          context,
        ).pushReplacementNamed(AppRouter.loginSignupSixSignIn);
        return;
      }

      if (loggedIn && !quickSignIn) {
        debugPrint(
          '[STARTUP_FLOW] Splash -> pushReplacementNamed(${AppRouter.homeOwnerInterface}) '
          '(session restore, no Quick Sign-In)',
        );
        Navigator.of(
          context,
        ).pushReplacementNamed(AppRouter.homeOwnerInterface);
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
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final maxW = constraints.maxWidth * 0.45;
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxW),
              child: Image.asset(
                'assets/images/ls_page_3_logo.png',
                fit: BoxFit.contain,
                alignment: Alignment.center,
                // No extra padding: matches native center-in-window gravity.
                filterQuality: FilterQuality.high,
              ),
            ),
          );
        },
      ),
    );
  }
}
