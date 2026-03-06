import 'dart:math' as math;

import 'package:app/core/layout/breakpoints.dart';
import 'package:flutter/widgets.dart';

enum DeviceSize { compact, medium, expanded }

extension ResponsiveContext on BuildContext {
  Size get screenSize => MediaQuery.sizeOf(this);

  DeviceSize get deviceSize {
    final width = screenSize.width;
    if (width < Breakpoints.medium) return DeviceSize.compact;
    if (width < Breakpoints.expanded) return DeviceSize.medium;
    return DeviceSize.expanded;
  }

  double scaled({
    required double min,
    required double max,
    double baseWidth = 390,
  }) {
    final factor = screenSize.width / baseWidth;
    final value = min * factor;
    return value.clamp(min, max);
  }

  double maxContentWidth() {
    switch (deviceSize) {
      case DeviceSize.compact:
        return math.min(600, screenSize.width);
      case DeviceSize.medium:
        return 720;
      case DeviceSize.expanded:
        return 860;
    }
  }
}
