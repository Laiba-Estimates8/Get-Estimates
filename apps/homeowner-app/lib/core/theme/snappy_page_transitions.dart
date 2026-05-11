import 'package:flutter/material.dart';

/// Instant full-screen route handoff (no fade, no slide) so pushes do not flash.
///
/// [AppRouter] named routes use [PageRouteBuilder] with zero duration; this theme
/// covers any remaining [MaterialPageRoute]-style pushes so they match.
class SnappyInstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const SnappyInstantPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

/// Default [PageTransitionsTheme]: no animation on Android / iOS.
const PageTransitionsTheme kSnappyPageTransitionsTheme = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: SnappyInstantPageTransitionsBuilder(),
    TargetPlatform.iOS: SnappyInstantPageTransitionsBuilder(),
  },
);
