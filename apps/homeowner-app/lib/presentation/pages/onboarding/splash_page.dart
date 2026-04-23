import 'package:app/app/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  /// Vector source of truth (replace [assets/images/Asset_1.svg] in the project).
  static const _logoSvgAsset = 'assets/images/Asset_1.svg';
  /// Raster fallback (native splash / launcher still use PNG from [tool/rasterize_asset1_svg_to_png.cjs]).
  static const _logoPngFallback = 'assets/images/Asset_1.png';

  /// One layout constant for t = 0 and the native `launch_background` handoff
  /// (centered bitmap; ~45% of width matches the generated splash on typical handsets).
  static const _logoWidthFraction = 0.45;

  static const _introDuration = Duration(milliseconds: 800);
  static const _scaleEnd = 1.2;

  /// After first frame, run the 800ms scale+fade.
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
    return SvgPicture.asset(
      _logoSvgAsset,
      fit: BoxFit.contain,
      alignment: Alignment.center,
      allowDrawingOutsideViewBox: true,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          _logoPngFallback,
          fit: BoxFit.contain,
          alignment: Alignment.center,
          filterQuality: FilterQuality.high,
        );
      },
    );
  }

  void _bootstrap() {
    // Next frame: zero gap after native splash — start continuous scaling + fade.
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
      final loggedIn = storage.isLoggedIn;
      final seenOnboarding = storage.hasSeenOnboarding;
      final quickSignIn = storage.quickSignInEnabled;

      debugPrint(
        '[STARTUP_FLOW] SplashPage: isLoggedIn=$loggedIn '
        'quickSignInEnabled=$quickSignIn hasSeenOnboarding=$seenOnboarding',
      );

      if (loggedIn && quickSignIn) {
        route = AppRouter.loginSignupSixSignIn;
      } else if (loggedIn && !quickSignIn) {
        route = AppRouter.homeOwnerInterface;
      } else if (seenOnboarding) {
        route = AppRouter.loginSignupOne;
      } else {
        route = AppRouter.onboardingTwo;
      }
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
    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      // No [SafeArea], [Padding], or insets: full-bleed to match the native window.
      body: SizedBox.expand(
        child: _runIntro
            ? TweenAnimationBuilder<double>(
                key: const ValueKey<String>('splash_continuous_scale'),
                tween: Tween<double>(begin: 0, end: 1),
                duration: _introDuration,
                curve: Curves.easeInOutCubic,
                onEnd: _onIntroEnd,
                child: _logoChild,
                builder: (context, t, child) =>
                    _buildLogoAtProgress(t, child!),
              )
            : _buildLogoAtProgress(0, _logoChild),
      ),
    );
  }

  /// [t] in [0, 1]: scale 1.0 -> [_scaleEnd], opacity 1.0 -> 0.0.
  Widget _buildLogoAtProgress(double t, Widget logo) {
    final scale = 1.0 + (_scaleEnd - 1.0) * t;
    final opacity = 1.0 - t;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth * _logoWidthFraction;
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.center,
                child: logo,
              ),
            ),
          ),
        );
      },
    );
  }
}
