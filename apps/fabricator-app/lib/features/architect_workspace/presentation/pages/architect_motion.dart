import 'package:flutter/material.dart';

/// Shared entrance motion for the architect workspace. The movement is subtle
/// and consistent so every tool feels like part of the same premium product.
class ArchitectReveal extends StatelessWidget {
  const ArchitectReveal({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 620),
    this.distance = 18,
  });

  final Widget child;
  final Duration duration;
  final double distance;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      duration: duration,
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: 1),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, distance * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
