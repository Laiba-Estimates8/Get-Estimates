import 'dart:async' show unawaited;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/data/services/firebase_initializer.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:app/core/services/notification_service.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  static const _seg0 = 'designs';
  static const _seg1 = ' to ';
  static const _seg2 = 'estimates';
  static const _totalChars = 7 + 4 + 9;

  // typing 1000 ms | hold 400 ms | fade 200 ms → total 1 600 ms
  // Shortened for snappier startup while keeping smooth timing.
  static const _textPhaseDuration = Duration(milliseconds: 1600);
  static const _typingFraction = 1000.0 / 1600.0; // 0.625
  static const _holdFraction = 1400.0 / 1600.0; // 0.875

  late final Future<String> _targetRoute;
  late final AnimationController _textController;
  late final Animation<double> _typingAnim;
  late final Animation<double> _textFadeAnim;

  bool _textVisible = false;

  @override
  void initState() {
    super.initState();

    _textController = AnimationController(
      duration: _textPhaseDuration,
      vsync: this,
    );
    _typingAnim = CurvedAnimation(
      parent: _textController,
      curve: const Interval(0.0, _typingFraction, curve: Curves.linear),
    );
    _textFadeAnim = CurvedAnimation(
      parent: _textController,
      curve: const Interval(_holdFraction, 1.0, curve: Curves.easeOut),
    );

    _textController.addStatusListener((status) {
      if (status == AnimationStatus.completed) _onIntroEnd();
    });

    _targetRoute = _resolveTargetRoute();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Hand off from white native splash to Flutter typewriter (same background).
      FlutterNativeSplash.remove();
      setState(() => _textVisible = true);
      _textController.forward();
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<String> _resolveTargetRoute() async {
    var route = AppRouter.onboardingTwo;
    try {
      await LocalStorageService.instance.ensureInitialized();
      // Phase 2.3: do not touch `FirebaseAuth.instance` until
      // `Firebase.initializeApp()` has resolved. The timeout keeps the
      // splash from stalling forever if init somehow never completes;
      // the catch block below handles a missing FirebaseAuth instance by
      // gracefully falling back to the onboarding/login route.
      await FirebaseInitializer.firebaseReady.timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
      if (!mounted) return route;

      final storage = LocalStorageService.instance;
      final firebaseUser = FirebaseAuth.instance.currentUser;
      final seenOnboarding = storage.hasSeenOnboarding;

      if (!seenOnboarding) {
        await storage.setIsLoggedIn(firebaseUser != null);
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

    // Initialize notifications and request runtime permissions after the
    // splash animation completes so permission prompts appear only after
    // the native-to-Flutter handoff.
    try {
      unawaited(NotificationService.instance.initialize());
    } catch (e, st) {
      debugPrint('[STARTUP_FLOW] NotificationService.init failed: $e');
      debugPrintStack(stackTrace: st);
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(route);

    // Phase 1 startup fix: defer runtime permission dialogs until AFTER
    // navigation. Before this change, awaiting each `permission.request()`
    // here held `pushReplacementNamed` until every modal dialog was
    // dismissed, leaving the splash Scaffold visible as a blank white
    // frame on first install. The prompts now appear over the destination
    // route instead.
    unawaited(_requestRuntimePermissionsAfterNavigation());
  }

  Future<void> _requestRuntimePermissionsAfterNavigation() async {
    try {
      final permissions = [
        Permission.camera,
        Permission.photos,
        Permission.locationWhenInUse,
      ];
      for (final permission in permissions) {
        try {
          final status = await permission.request();
          debugPrint('[STARTUP_FLOW] permission $permission -> $status');
        } catch (e) {
          debugPrint('[STARTUP_FLOW] permission $permission error: $e');
        }
      }
    } catch (e, st) {
      debugPrint('[STARTUP_FLOW] permission requests failed: $e');
      debugPrintStack(stackTrace: st);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : Colors.white,
        extendBodyBehindAppBar: true,
        body: SizedBox.expand(
          child: !_textVisible
              ? const SizedBox.shrink()
              : AnimatedBuilder(
                  animation: _textController,
                  builder: (context, _) => _buildTextPhase(isDark),
                ),
        ),
      ),
    );
  }

  Widget _buildTextPhase(bool isDark) {
    final charCount = (_typingAnim.value * _totalChars).round().clamp(
      0,
      _totalChars,
    );
    final textOpacity = (1.0 - _textFadeAnim.value).clamp(0.0, 1.0);

    final c0 = charCount.clamp(0, _seg0.length);
    final c1 = (charCount - _seg0.length).clamp(0, _seg1.length);
    final c2 = (charCount - _seg0.length - _seg1.length).clamp(0, _seg2.length);

    const baseStyle = TextStyle(
      fontFamily: 'AloeveraSans',
      fontWeight: FontWeight.w600,
      fontSize: 28,
      height: 1.2,
      letterSpacing: -0.3,
    );

    return Center(
      child: Opacity(
        opacity: textOpacity,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (c0 > 0)
              Text(
                _seg0.substring(0, c0),
                style: baseStyle.copyWith(
                  color: isDark ? Colors.white : const Color(0xFF131313),
                ),
              ),
            if (c1 > 0)
              Text(
                _seg1.substring(0, c1),
                style: baseStyle.copyWith(
                  color: isDark ? Colors.white : const Color(0xFF000000),
                ),
              ),
            if (c2 > 0)
              ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [AppColors.primaryGrStart, AppColors.primaryGrEnd],
                ).createShader(bounds),
                child: Text(
                  _seg2.substring(0, c2),
                  style: baseStyle.copyWith(color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
