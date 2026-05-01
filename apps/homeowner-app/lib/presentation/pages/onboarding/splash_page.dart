import 'dart:ui' show lerpDouble;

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

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  /// Full brand lockup; matches native splash + launcher (see [pubspec] flutter_native_splash).
  static const _logoPng = 'assets/images/artboard_1.png';

  /// One layout constant for t = 0 and the native `launch_background` handoff.
  /// Applied to **both** width and height so wide/tall lockups never overflow
  /// a single axis (which caused clipping on iOS and some aspect ratios).
  static const _logoBoxFraction = 1.0;

  static const _introDuration = Duration(milliseconds: 1400);
  static const _holdDurationMs = 800.0;
  static const _holdEnd = _holdDurationMs / 1400.0; // ~0.571

  /// Resolved while the intro runs so navigation is ready at [onEnd].
  late final Future<String> _targetRoute;

  late final Widget _logoChild;
  late final AnimationController _controller;
  late final Animation<double> _holdAnim;
  late final Animation<double> _zoomAnim;
  late final Animation<double> _fadeAnim;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _logoChild = _buildLogoChild();
    _controller = AnimationController(duration: _introDuration, vsync: this);
    _holdAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, _holdEnd),
    );
    _zoomAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(_holdEnd, 1.0, curve: Curves.easeInCubic),
    );
    _fadeAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(_holdEnd, 1.0, curve: Curves.easeInCubic),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _onIntroEnd();
      }
    });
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
    // Next frame: match native white splash, then run hold+zoom+fade timeline.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      _controller.forward();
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
  void dispose() {
    _controller.dispose();
    super.dispose();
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
          child: !_ready
              ? const SizedBox.shrink()
              : AnimatedBuilder(
                  animation: _controller,
                  child: _logoChild,
                  builder: (context, child) {
                    final opacity = 1.0 - _fadeAnim.value;
                    return Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: _buildLogoAtProgress(
                        _controller.value,
                        child!,
                        zoomValue: _zoomAnim.value,
                        holdValue: _holdAnim.value,
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  /// Phase 1: static logo hold (0.._holdEnd). Phase 2: zoom to fill (..1.0).
  Widget _buildLogoAtProgress(
    double t,
    Widget logo, {
    required double zoomValue,
    required double holdValue,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth * _logoBoxFraction;
        final maxH = constraints.maxHeight * _logoBoxFraction;
        final logoWidth = constraints.maxWidth * _logoBoxFraction;
        final fillScale = (constraints.maxWidth / logoWidth) * 1.5;
        final scale = t < _holdEnd
            ? 1.0
            : (lerpDouble(1.0, fillScale, zoomValue) ?? fillScale);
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
