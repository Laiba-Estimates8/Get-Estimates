import 'dart:async' show unawaited;

import 'package:app/app/di/injection.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/features/authentication/domain/entities/startup_target.dart';
import 'package:app/features/authentication/domain/usecases/resolve_startup_target_usecase.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:go_router/go_router.dart';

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
  static const _textPhaseDuration = Duration(milliseconds: 1600);
  static const _typingFraction = 1000.0 / 1600.0;
  static const _holdFraction = 1400.0 / 1600.0;

  late final Future<StartupTarget> _targetRoute;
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
      if (status == AnimationStatus.completed) {
        _onIntroEnd();
      }
    });

    _targetRoute = _resolveTargetRoute();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FlutterNativeSplash.remove();
      unawaited(_startRouting());
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<StartupTarget> _resolveTargetRoute() async {
    try {
      final target = await getIt<ResolveStartupTargetUseCase>().call();
      appDebugLog('[STARTUP_FLOW] Fabricator Splash route=${target.route}');
      return target;
    } catch (e, st) {
      appDebugLog('[STARTUP_FLOW] Fabricator Splash failed: $e');
      appDebugStack(stackTrace: st);
      return const StartupTarget(route: AppRouter.onboardingTwo);
    }
  }

  Future<void> _startRouting() async {
    final target = await _targetRoute;
    if (!mounted) return;
    if (target.isPhoneAuthRestore) {
      context.goNamed(target.route, extra: target.arguments);
      return;
    }

    setState(() => _textVisible = true);
    _textController.forward();
  }

  Future<void> _onIntroEnd() async {
    final target = await _targetRoute;
    if (!mounted) return;
    context.goNamed(target.route, extra: target.arguments);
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
