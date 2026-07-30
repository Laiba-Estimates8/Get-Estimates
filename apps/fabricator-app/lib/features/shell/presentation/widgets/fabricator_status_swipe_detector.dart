import 'package:flutter/material.dart';

class FabricatorStatusSwipeDetector extends StatefulWidget {
  const FabricatorStatusSwipeDetector({
    super.key,
    required this.child,
    required this.onSwipeRight,
    required this.activationTop,
    required this.activationBottom,
    this.horizontalInset = 36,
    this.horizontalThreshold = 92,
    this.verticalTolerance = 48,
  });

  final Widget child;
  final VoidCallback onSwipeRight;
  final double activationTop;
  final double activationBottom;
  final double horizontalInset;
  final double horizontalThreshold;
  final double verticalTolerance;

  @override
  State<FabricatorStatusSwipeDetector> createState() =>
      _FabricatorStatusSwipeDetectorState();
}

class _FabricatorStatusSwipeDetectorState
    extends State<FabricatorStatusSwipeDetector> {
  int? _pointer;
  Offset? _start;

  void _clearTracking() {
    _pointer = null;
    _start = null;
  }

  void _onPointerDown(PointerDownEvent event) {
    final width = context.size?.width ?? 0;
    final position = event.localPosition;
    final withinHorizontalBounds =
        position.dx >= widget.horizontalInset &&
        position.dx <= width - widget.horizontalInset;
    final withinVerticalBounds =
        position.dy >= widget.activationTop &&
        position.dy <= widget.activationBottom;
    if (!withinHorizontalBounds || !withinVerticalBounds) {
      _clearTracking();
      return;
    }
    _pointer = event.pointer;
    _start = position;
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (_pointer != event.pointer || _start == null) return;
    final delta = event.localPosition - _start!;
    if (delta.dx < -12 || delta.dy.abs() > widget.verticalTolerance) {
      _clearTracking();
      return;
    }
    if (delta.dx >= widget.horizontalThreshold &&
        delta.dx >= delta.dy.abs() * 1.8) {
      _clearTracking();
      widget.onSwipeRight();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: (_) => _clearTracking(),
      onPointerCancel: (_) => _clearTracking(),
      child: widget.child,
    );
  }
}
