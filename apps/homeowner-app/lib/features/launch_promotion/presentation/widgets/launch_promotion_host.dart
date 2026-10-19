import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../bloc/launch_promotion_cubit.dart';
import 'launch_promotion_dialog.dart';

/// Waits for home so onboarding, authentication and deep links stay usable.
class LaunchPromotionHost extends StatefulWidget {
  const LaunchPromotionHost({
    super.key,
    required this.router,
    required this.homePath,
    required this.explorePath,
    required this.child,
    this.beforePromotion,
  });

  final GoRouter router;
  final String homePath;
  final String explorePath;
  final Widget child;
  final Future<void> Function(BuildContext context)? beforePromotion;

  @override
  State<LaunchPromotionHost> createState() => _LaunchPromotionHostState();
}

class _LaunchPromotionHostState extends State<LaunchPromotionHost>
    with WidgetsBindingObserver {
  final _cubit = LaunchPromotionCubit();
  bool _backgrounded = false;
  bool _dialogOpen = false;
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.router.routerDelegate.addListener(_schedulePromotion);
    _schedulePromotion();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Inactive also occurs for permission prompts and notification shade;
    // only a real background visit counts as another app open.
    if (state == AppLifecycleState.paused) _backgrounded = true;
    if (state == AppLifecycleState.resumed && _backgrounded) {
      _backgrounded = false;
      if (!_dialogOpen) _cubit.appOpened();
      _schedulePromotion();
    }
  }

  void _schedulePromotion() {
    if (_scheduled || !mounted) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted || _backgrounded || _dialogOpen || !_cubit.state) return;
      if (widget.router.routerDelegate.currentConfiguration.uri.path !=
          widget.homePath) {
        return;
      }
      final navigator = widget.router.routerDelegate.navigatorKey.currentState;
      if (navigator == null) return;
      _showPromotion(navigator);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _showPromotion(NavigatorState navigator) async {
    _dialogOpen = true;
    try {
      await widget.beforePromotion?.call(navigator.context);
    } catch (_) {
      // Optional startup preferences cannot prevent navigation or promotions.
    }
    if (!mounted || !navigator.mounted) return;
    _cubit.presented();
    final explore = await navigator.push<bool>(
      DialogRoute<bool>(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.62),
        settings: const RouteSettings(name: 'homeowner-launch-promotion'),
        builder: (_) => const LaunchPromotionDialog(),
      ),
    );
    _dialogOpen = false;
    if (!mounted) return;
    if (explore == true) widget.router.push(widget.explorePath);
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_schedulePromotion);
    WidgetsBinding.instance.removeObserver(this);
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
