import 'dart:async' show unawaited;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/shared/models/homeowner_auth_access.dart';
import 'package:app/features/auth/presentation/navigation/homeowner_auth_gate.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/services/firebase_initializer.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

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

  late final Future<_StartupTarget> _targetRoute;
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
      unawaited(_startRouting());
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<_StartupTarget> _resolveTargetRoute() async {
    final traceId = HomeownerLogger.ensureTraceId('startup');
    var target = const _StartupTarget(route: AppRouter.onboardingTwo);
    try {
      await LocalStorageService.instance.ensureInitialized();
      final storage = LocalStorageService.instance;
      final seenOnboarding = storage.hasSeenOnboarding;

      if (seenOnboarding) {
        await storage.clearExpiredPendingPhoneAuth();
        final pendingPhoneAuth = storage.getPendingPhoneAuth();
        if (pendingPhoneAuth != null) {
          await storage.setIsLoggedIn(false);
          return pendingPhoneAuth.hasVerificationId
              ? _StartupTarget(
                  route: AppRouter.loginSignupFiveOtpVerification,
                  arguments: pendingPhoneAuth.toRouteArguments(),
                )
              : _StartupTarget(
                  route: pendingPhoneAuth.flow == 'signin'
                      ? AppRouter.loginSignupSixSignIn
                      : AppRouter.loginSignupFourPhoneNumber,
                  arguments: pendingPhoneAuth.toRouteArguments(),
                );
        }
      }

      // Splash owns bootstrap sequencing only: wait for Firebase startup, then
      // delegate auth/session interpretation to the auth session boundary.
      await FirebaseInitializer.firebaseReady.timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
      if (!mounted) return target;

      await HomeownerAuthSessionUseCase.instance.synchronizeWithCurrentUser();
      final accessState = HomeownerAuthGate.currentAccessState(
        pendingPhoneAuth: storage.getPendingPhoneAuth(),
      );

      if (!seenOnboarding) {
        await storage.setIsLoggedIn(
          HomeownerAuthSessionUseCase.instance.isAuthenticated,
        );
        target = const _StartupTarget(route: AppRouter.onboardingTwo);
      } else {
        switch (accessState) {
          case HomeownerAuthAccessState.guest:
            await storage.setIsLoggedIn(false);
            target = const _StartupTarget(route: AppRouter.homeOwnerInterface);
            break;
          case HomeownerAuthAccessState.pendingOtp:
            break;
          case HomeownerAuthAccessState.authenticated:
            await storage.clearPendingPhoneAuth();
            await HomeownerAuthSessionUseCase.instance
                .markResolverAuthenticated();
            target = const _StartupTarget(route: AppRouter.homeOwnerInterface);
            break;
        }
      }

      final route = target.route;
      final targetLabel = route == AppRouter.homeOwnerInterface
          ? 'home'
          : route == AppRouter.loginSignupFiveOtpVerification
          ? 'phone-auth-otp'
          : route == AppRouter.loginSignupSixSignIn
          ? 'phone-auth-signin'
          : route == AppRouter.loginSignupFourPhoneNumber
          ? 'phone-auth-resume'
          : route == AppRouter.onboardingTwo
          ? 'onboarding'
          : 'guest-home';
      HomeownerLogger.info('startup_route_resolved', {
        'feature': 'startup',
        'route': 'splash_page',
        'traceId': traceId,
        'hasSeenOnboarding': seenOnboarding,
        'accessState': accessState.name,
        'targetRoute': route,
        'targetLabel': targetLabel,
      });
    } catch (e, st) {
      HomeownerLogger.error(
        'startup_route_resolve_failed',
        {
          'feature': 'startup',
          'route': 'splash_page',
          'traceId': traceId,
          'errorType': e.runtimeType.toString(),
        },
        error: e,
        stackTrace: st,
      );
    }
    return target;
  }

  Future<void> _startRouting() async {
    final target = await _targetRoute;
    if (!mounted) return;
    if (target.isPhoneAuthRestore) {
      HomeownerLogger.info('startup_restore_pending_otp_route', {
        'feature': 'startup',
        'route': 'splash_page',
        'traceId': HomeownerLogger.ensureTraceId('startup'),
        'targetRoute': target.route,
      });
      Navigator.of(
        context,
      ).pushReplacementNamed(target.route, arguments: target.arguments);
      return;
    }

    setState(() => _textVisible = true);
    _textController.forward();
  }

  Future<void> _onIntroEnd() async {
    final target = await _targetRoute;
    if (!mounted) return;
    HomeownerLogger.info('startup_intro_complete_navigate', {
      'feature': 'startup',
      'route': 'splash_page',
      'traceId': HomeownerLogger.ensureTraceId('startup'),
      'targetRoute': target.route,
    });
    Navigator.of(
      context,
    ).pushReplacementNamed(target.route, arguments: target.arguments);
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

class _StartupTarget {
  const _StartupTarget({required this.route, this.arguments});

  final String route;
  final Object? arguments;

  bool get isPhoneAuthRestore =>
      route == AppRouter.loginSignupFiveOtpVerification ||
      route == AppRouter.loginSignupFourPhoneNumber ||
      route == AppRouter.loginSignupSixSignIn;
}
