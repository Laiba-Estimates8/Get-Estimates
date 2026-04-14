import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';

typedef ResponsivePageBuilder =
    Widget Function(BuildContext context, ResponsivePageData data);

class ResponsivePageData {
  const ResponsivePageData({
    required this.width,
    required this.height,
    required this.scaleX,
    required this.scaleY,
    required this.topOffset,
    required this.bottomOffset,
  });

  final double width;
  final double height;
  final double scaleX;
  final double scaleY;
  final double topOffset;
  final double bottomOffset;

  double sx(double value) => value * scaleX;
  double sy(double value) => value * scaleY;
  double sr(double value) => value * (scaleX < scaleY ? scaleX : scaleY);
  double sp(double value) => value.sp;

  /// Bottom inset under pinned white chrome (bottom nav, wizard/progress footers).
  /// At least [bottomOffset], with a height share floor when insets under-report.
  double get pinnedChromeBottomInset {
    final pctFloor = (height * 0.032).clamp(10.0, 56.0);
    return math.max(bottomOffset, pctFloor);
  }

  /// Outer height of [HomeOwnerBottomNav] when it pads for the system bottom inset.
  double get homeOwnerBottomNavOuterHeight =>
      sy(64).clamp(58.0, 68.0) + pinnedChromeBottomInset;

  /// Scroll bottom padding when [HomeOwnerBottomNav] is [Positioned] at `bottom: 0`.
  double get stackedHomeOwnerNavContentBottomPad {
    final pct = (height * 0.022).clamp(6.0, 22.0);
    return homeOwnerBottomNavOuterHeight + sy(16) + sy(24) + pct;
  }

  /// Height available for positioned content after safe-area adjustments.
  double get availableHeight => height - topOffset - bottomOffset;

  /// Keeps a preferred box height inside the visible viewport on short screens.
  double fitHeight({
    required double preferredHeight,
    required double top,
    required double minHeight,
    double bottomSpacing = 0,
  }) {
    final maxHeight = availableHeight - top - bottomSpacing;
    if (maxHeight <= minHeight) return maxHeight.clamp(0.0, minHeight);
    return preferredHeight <= maxHeight ? preferredHeight : maxHeight;
  }

  /// Clamps top position so the child never gets cut off at the bottom.
  double fitTop({
    required double preferredTop,
    required double childHeight,
    double minTop = 0,
    double bottomSpacing = 0,
  }) {
    final maxTop = availableHeight - childHeight - bottomSpacing;
    if (maxTop <= minTop) return maxTop;
    return preferredTop.clamp(minTop, maxTop);
  }

  /// Same sizing as [ResponsivePage] uses internally (for chrome like bottom nav
  /// that sits outside a nested [ResponsivePage] body).
  factory ResponsivePageData.fromConstraints(
    BuildContext context,
    BoxConstraints constraints, {
    required double designWidth,
    required double designHeight,
  }) {
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    final scaleX = width / designWidth;
    final scaleY = height / designHeight;
    final viewPad = MediaQuery.viewPaddingOf(context);
    final padding = MediaQuery.paddingOf(context);
    final reportedBottom = math.max(viewPad.bottom, padding.bottom);
    final pctFallback = (height * 0.025).clamp(12.0, 40.0);
    final bottomSafe =
        reportedBottom > 1.0 ? reportedBottom : pctFallback;

    return ResponsivePageData(
      width: width,
      height: height,
      scaleX: scaleX,
      scaleY: scaleY,
      topOffset: (viewPad.top - (44 * scaleY)).clamp(0.0, 24.0),
      bottomOffset: bottomSafe,
    );
  }
}

class ResponsivePage extends StatelessWidget {
  const ResponsivePage({
    super.key,
    required this.designWidth,
    required this.designHeight,
    required this.builder,
    this.backgroundColor,
    this.decoration,
    this.statusBarBackgroundColor,
    this.statusBarForegroundColor,
  });

  final double designWidth;
  final double designHeight;
  final ResponsivePageBuilder builder;
  final Color? backgroundColor;
  final Decoration? decoration;
  final Color? statusBarBackgroundColor;
  final Color? statusBarForegroundColor;

  Color _resolveTopStatusBarColor(BuildContext context) {
    if (statusBarBackgroundColor != null) return statusBarBackgroundColor!;
    if (decoration is BoxDecoration) {
      final box = decoration! as BoxDecoration;
      if (box.gradient != null && box.gradient!.colors.isNotEmpty) {
        return box.gradient!.colors.first;
      }
      if (box.color != null) return box.color!;
    }
    if (backgroundColor != null) return backgroundColor!;
    return Theme.of(context).scaffoldBackgroundColor;
  }

  Color _resolveStatusBarForegroundColor(BuildContext context) {
    if (statusBarForegroundColor != null) return statusBarForegroundColor!;
    final topColor = _resolveTopStatusBarColor(context);
    final needsLightIcons = topColor.computeLuminance() < 0.5;
    return needsLightIcons ? Colors.white : const Color(0xFF1A1A1A);
  }

  SystemUiOverlayStyle _overlayStyleFor(BuildContext context) {
    final foreground = _resolveStatusBarForegroundColor(context);
    final background = statusBarBackgroundColor ?? Colors.transparent;
    final useLightIcons = foreground.computeLuminance() > 0.5;
    return SystemUiOverlayStyle(
      statusBarColor: background,
      statusBarIconBrightness: useLightIcons
          ? Brightness.light
          : Brightness.dark,
      statusBarBrightness: useLightIcons ? Brightness.dark : Brightness.light,
    );
  }

  @override
  Widget build(BuildContext context) {
    final shouldShowMockStatusBar =
        kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final scaleX = width / designWidth;
        final scaleY = height / designHeight;
        final viewPad = MediaQuery.viewPaddingOf(context);
        final padding = MediaQuery.paddingOf(context);
        final reportedBottom = math.max(viewPad.bottom, padding.bottom);
        final pctFallback = (height * 0.025).clamp(12.0, 40.0);
        final bottomSafe =
            reportedBottom > 1.0 ? reportedBottom : pctFallback;

        final data = ResponsivePageData(
          width: width,
          height: height,
          scaleX: scaleX,
          scaleY: scaleY,
          topOffset: (viewPad.top - (44 * scaleY)).clamp(0.0, 24.0),
          bottomOffset: bottomSafe,
        );

        final resolvedForeground = _resolveStatusBarForegroundColor(context);
        final overlayStyle = _overlayStyleFor(context);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: Scaffold(
            backgroundColor: backgroundColor,
            body: SizedBox.expand(
              child: Stack(
                children: [
                  Container(
                    decoration: decoration,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: data.topOffset,
                        bottom: 0,
                      ),
                      child: builder(context, data),
                    ),
                  ),
                  if (shouldShowMockStatusBar)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: _GlobalStatusBar(
                        height: (44 * scaleY).clamp(38.0, 48.0),
                        backgroundColor:
                            statusBarBackgroundColor ?? Colors.transparent,
                        foregroundColor: resolvedForeground,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GlobalStatusBar extends StatelessWidget {
  const _GlobalStatusBar({
    required this.height,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final double height;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        color: backgroundColor,
        child: Row(
          children: [
            Text(
              '9:41',
              style: TextStyle(
                color: foregroundColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.0,
              ),
            ),
            Spacer(),
            Icon(Icons.signal_cellular_alt, color: foregroundColor, size: 14),
            SizedBox(width: 4),
            Icon(Icons.wifi, color: foregroundColor, size: 14),
            SizedBox(width: 4),
            Icon(Icons.battery_full, color: foregroundColor, size: 16),
          ],
        ),
      ),
    );
  }
}
