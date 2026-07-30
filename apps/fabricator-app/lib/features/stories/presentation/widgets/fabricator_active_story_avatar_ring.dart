import 'dart:math' as math;

import 'package:flutter/material.dart';

typedef FabricatorStoryAvatarBuilder = Widget Function(double avatarSize);

class FabricatorActiveStoryAvatarRing extends StatefulWidget {
  const FabricatorActiveStoryAvatarRing({
    required this.active,
    required this.size,
    required this.avatarBuilder,
    this.ringWidth = 3,
    super.key,
  });

  final bool active;
  final double size;
  final double ringWidth;
  final FabricatorStoryAvatarBuilder avatarBuilder;

  @override
  State<FabricatorActiveStoryAvatarRing> createState() =>
      _FabricatorActiveStoryAvatarRingState();
}

class _FabricatorActiveStoryAvatarRingState
    extends State<FabricatorActiveStoryAvatarRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(FabricatorActiveStoryAvatarRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    if (widget.active) {
      _controller.repeat();
    } else {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ringInset = widget.ringWidth + 2;
    final avatarSize = math.max(0, widget.size - (ringInset * 2)).toDouble();
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.active)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Transform.rotate(
                      angle: _controller.value * math.pi * 2,
                      child: child,
                    );
                  },
                  child: CustomPaint(
                    painter: _FabricatorActiveStoryRingPainter(
                      width: widget.ringWidth,
                    ),
                  ),
                ),
              ),
            ),
          SizedBox.square(
            dimension: widget.active ? avatarSize : widget.size,
            child: widget.avatarBuilder(
              widget.active ? avatarSize : widget.size,
            ),
          ),
        ],
      ),
    );
  }
}

class _FabricatorActiveStoryRingPainter extends CustomPainter {
  const _FabricatorActiveStoryRingPainter({required this.width});

  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final ringRect = rect.deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        colors: [
          Color(0xFFFF8A34),
          Color(0xFF2F80ED),
          Color(0xFF55A77E),
          Color(0xFFFF8A34),
        ],
        stops: [0, 0.34, 0.68, 1],
      ).createShader(rect);
    canvas.drawOval(ringRect, paint);
  }

  @override
  bool shouldRepaint(_FabricatorActiveStoryRingPainter oldDelegate) {
    return oldDelegate.width != width;
  }
}
