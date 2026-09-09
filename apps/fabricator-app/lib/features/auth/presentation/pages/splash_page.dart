import 'dart:async' show unawaited;

import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/repositories/auth_route_repository.dart';
import 'package:app/features/auth/domain/entities/startup_target.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/presentation/cubit/splash_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  static const _seg0 = 'Designs';
  static const _seg1 = ' to ';
  static const _seg2 = 'Estimates';
  static const _totalChars = _seg0.length + _seg1.length + _seg2.length;
  static const _textPhaseDuration = Duration(milliseconds: 1600);
  static const _typingFraction = 1000.0 / 1600.0;
  static const _holdFraction = 1400.0 / 1600.0;

  late final SplashCubit _splashCubit = getIt<SplashCubit>();
  late final AnimationController _textController;
  late final Animation<double> _typingAnim;
  late final Animation<double> _textFadeAnim;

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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FlutterNativeSplash.remove();
      unawaited(_splashCubit.initialize());
    });
  }

  @override
  void dispose() {
    _splashCubit.close();
    _textController.dispose();
    super.dispose();
  }

  void _handleState(BuildContext context, SplashState state) {
    if (state.status != SplashStatus.ready) return;
    if (!state.showIntro) {
      unawaited(_navigateToTarget(state));
      return;
    }
    if (_textController.isCompleted) {
      unawaited(_navigateToTarget(state));
      return;
    }
    if (!_textController.isAnimating && _textController.value == 0) {
      _textController.forward();
    }
  }

  void _onIntroEnd() {
    final state = _splashCubit.state;
    if (!mounted || state.status != SplashStatus.ready) return;
    unawaited(_navigateToTarget(state));
  }

  Future<void> _navigateToTarget(SplashState state) async {
    if (state.target.resumePendingIntent) {
      final intent = LocalStorageService.instance
          .getPendingFabricatorAuthIntent();
      if (intent != null && intent.routeName.isNotEmpty) {
        await LocalStorageService.instance.clearPendingFabricatorAuthIntent();
        if (!mounted) return;
        context.goNamed(intent.routeName, extra: intent.routeArguments);
        return;
      }
    }
    if (!mounted) return;
    if (state.target.destination == StartupDestination.homePreview &&
        normalizeStartupAuthRole(
              LocalStorageService.instance.selectedAuthRole,
            ) ==
            'architect') {
      if (FirebaseAuth.instance.currentUser == null) {
        if (!mounted) return;
        context.goNamed(AppRouter.architectWorkspace);
        return;
      }
      final architectRoute = await getIt<AuthRouteRepository>()
          .routeForCurrentUser();
      if (!mounted) return;
      context.go(architectRoute);
      return;
    }
    context.goNamed(
      AppRouter.routeForStartupDestination(state.target.destination),
      extra: state.target.arguments,
    );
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
        body: BlocProvider.value(
          value: _splashCubit,
          child: BlocListener<SplashCubit, SplashState>(
            listener: _handleState,
            child: SizedBox.expand(
              child: BlocBuilder<SplashCubit, SplashState>(
                builder: (context, state) {
                  if (state.status == SplashStatus.failed) {
                    return _buildStartupFailure(isDark);
                  }
                  if (!state.showIntro) {
                    return const SizedBox.shrink();
                  }
                  return AnimatedBuilder(
                    animation: _textController,
                    builder: (context, _) => _buildTextPhase(isDark),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStartupFailure(bool isDark) {
    final foreground = isDark ? Colors.white : AppColors.darkText;
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, size: 48, color: foreground),
              const SizedBox(height: 20),
              Text(
                'Unable to connect',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Check your connection and try again.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: foreground.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _splashCubit.retry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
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
      letterSpacing: 0,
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
