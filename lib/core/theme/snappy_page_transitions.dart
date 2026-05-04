import 'package:flutter/material.dart';

/// Snappy, GPU-friendly full-screen route transitions: opacity only (no slide).
/// Used in [PageTransitionsTheme] for Android and iOS.
///
/// `MaterialApp` `onGenerateRoute` [PageRouteBuilder] uses `Duration.zero` in
/// `app_router.dart` (no fade); this theme still applies to other page routes.
class SnappyFadePageTransitionsBuilder extends PageTransitionsBuilder {
  const SnappyFadePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(opacity: animation, child: child);
  }
}

/// Default [PageTransitionsTheme] for Android and iOS: fast fade, no slide.
const PageTransitionsTheme kSnappyPageTransitionsTheme = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: SnappyFadePageTransitionsBuilder(),
    TargetPlatform.iOS: SnappyFadePageTransitionsBuilder(),
  },
);
