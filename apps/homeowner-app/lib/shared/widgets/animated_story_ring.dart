import 'dart:math' as math;

import 'package:flutter/material.dart';

class AnimatedStoryRing extends StatefulWidget {
  const AnimatedStoryRing({
    super.key,
    required this.side,
    required this.radius,
    required this.child,
    this.width,
    this.height,
  });

  final double side;
  final double? width;
  final double? height;
  final double radius;
  final Widget child;

  @override
  State<AnimatedStoryRing> createState() => _AnimatedStoryRingState();
}

class _AnimatedStoryRingState extends State<AnimatedStoryRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: Padding(padding: const EdgeInsets.all(4), child: widget.child),
      builder: (context, child) {
        return Container(
          width: widget.width ?? widget.side,
          height: widget.height ?? widget.side,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: SweepGradient(
              transform: GradientRotation(_controller.value * math.pi * 2),
              colors: const [
                Color(0xFFF97316),
                Color(0xFF16A34A),
                Color(0xFF0F2A5F),
                Color(0xFFF97316),
              ],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x18000000),
                blurRadius: 5,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: child,
        );
      },
    );
  }
}
