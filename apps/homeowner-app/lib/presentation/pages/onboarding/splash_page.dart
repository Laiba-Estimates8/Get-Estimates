import 'package:app/app/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  /// Full brand lockup; matches native splash + launcher (see [pubspec] flutter_native_splash).
  static const _logoPng = 'assets/images/artboard_1.png';

  /// One layout constant for t = 0 and the native `launch_background` handoff.
  /// Applied to **both** width and height so wide/tall lockups never overflow
  /// a single axis (which caused clipping on iOS and some aspect ratios).
  static const _logoBoxFraction = 0.45;

  static const _introDuration = Duration(milliseconds: 800);
  /// Zoom-in: start smaller, ease to 1.0, then [pushReplacement].
  static const _scaleStart = 0.82;
  static const _scaleEnd = 1.0;

  /// After first frame, run the 800ms zoom-in, then [Navigator.pushReplacementNamed].
  bool _runIntro = false;

  /// Resolved while the intro runs so navigation is ready at [onEnd].
  late final Future<String> _targetRoute;

  late final Widget _logoChild;

  @override
  void initState() {
    super.initState();
    _logoChild = _buildLogoChild();
    _targetRoute = _resolveTargetRoute();
    _bootstrap();
  }

  Widget _buildLogoChild() {
    return Image.asset(
      _logoPng,
      fit: BoxFit.contain,
      alignment: Alignment.center,
      filterQuality: FilterQuality.high,
    );
  }

  void _bootstrap() {
    // Next frame: match native white splash, then run zoom-in, then navigate.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _runIntro = true);
    });
  }

  Future<String> _resolveTargetRoute() async {
    var route = AppRouter.onboardingTwo;
    try {
      await LocalStorageService.instance.ensureInitialized();
      if (!mounted) return route;

      final storage = LocalStorageService.instance;
      final firebaseUser = FirebaseAuth.instance.currentUser;
      final seenOnboarding = storage.hasSeenOnboarding;

      // Order matters: do not send users to the home role until they have
      // completed onboarding at least once. Otherwise a restored Firebase
      // session (or keychain) skips login/onboarding.
      if (!seenOnboarding) {
        if (firebaseUser != null) {
          await storage.setIsLoggedIn(true);
        } else {
          await storage.setIsLoggedIn(false);
        }
        route = AppRouter.onboardingTwo;
      } else if (firebaseUser == null) {
        await storage.setIsLoggedIn(false);
        route = AppRouter.loginSignupOne;
      } else {
        await storage.setIsLoggedIn(true);
        route = AppRouter.homeOwnerInterface;
      }

      final targetLabel = route == AppRouter.homeOwnerInterface
          ? 'home'
          : route == AppRouter.onboardingTwo
              ? 'onboarding'
              : 'login';
      debugPrint(
        '[STARTUP_FLOW] SplashPage: hasSeenOnboarding=$seenOnboarding '
        'firebaseUser=${firebaseUser != null} -> $targetLabel',
      );
    } catch (e, st) {
      debugPrint('[STARTUP_FLOW] SplashPage._resolveTargetRoute failed: $e');
      debugPrintStack(stackTrace: st);
    }
    return route;
  }

  Future<void> _onIntroEnd() async {
    final route = await _targetRoute;
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        extendBodyBehindAppBar: true,
        // No [SafeArea], [Padding], or insets: full-bleed to match the native window.
        body: SizedBox.expand(
          child: _runIntro
              ? TweenAnimationBuilder<double>(
                  key: const ValueKey<String>('splash_zoom_in'),
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: _introDuration,
                  curve: Curves.easeOutCubic,
                  onEnd: _onIntroEnd,
                  child: _logoChild,
                  builder: (context, t, child) =>
                      _buildLogoAtProgress(t, child!),
                )
              : _buildLogoAtProgress(0, _logoChild),
        ),
      ),
    );
  }

  /// [t] in [0, 1]: zoom-in [_scaleStart] -> [_scaleEnd] (logo stays fully opaque).
  Widget _buildLogoAtProgress(double t, Widget logo) {
    final scale = _scaleStart + (_scaleEnd - _scaleStart) * t;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth * _logoBoxFraction;
        final maxH = constraints.maxHeight * _logoBoxFraction;
        return Center(
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.center,
            child: SizedBox(
              width: maxW,
              height: maxH,
              child: logo,
            ),
          ),
        );
      },
    );
  }
}
