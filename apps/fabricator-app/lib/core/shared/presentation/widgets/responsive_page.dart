import 'dart:math' as math;

import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_nav_bar_metrics.dart';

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
  double get pinnedChromeBottomInset {
    final pctFloor = (height * 0.032).clamp(10.0, 56.0);
    return math.max(bottomOffset, pctFloor);
  }

  /// Outer height of bottom nav when it pads for the system bottom inset.
  double get fabricatorBottomNavOuterHeight =>
      fabricatorNavBarContentHeight(sy) + pinnedChromeBottomInset;

  /// Bottom inset used by floating stacked-route fabricator chrome, matching the
  /// homeowner shell pattern so the route body paints under the nav instead of
  /// reserving an opaque block behind it.
  double fabricatorNavOverlayHeight(BuildContext context) {
    final viewBottom = MediaQuery.viewPaddingOf(context).bottom;
    final paddingBottom = MediaQuery.paddingOf(context).bottom;
    final gestureBottom = MediaQuery.systemGestureInsetsOf(context).bottom;
    final reportedBottom = math.max(
      math.max(viewBottom, paddingBottom),
      gestureBottom,
    );
    final safeBottom = reportedBottom > 0.5 ? reportedBottom : bottomOffset;
    return fabricatorNavBarContentHeight(sy) + safeBottom;
  }

  /// Backward-compatible alias used by older fabricator flow pages copied from the
  /// homeowner sizing model.
  double get homeOwnerBottomNavOuterHeight => fabricatorBottomNavOuterHeight;

  /// Scroll bottom padding when bottom nav is [Positioned] at `bottom: 0`.
  double get stackedFabricatorNavContentBottomPad => fabricatorBottomNavOuterHeight;

  /// Backward-compatible alias used by older fabricator flow pages copied from the
  /// homeowner sizing model.
  double get stackedHomeOwnerNavContentBottomPad =>
      stackedFabricatorNavContentBottomPad;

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

  bool _shouldUseDarkScaffoldBackground(BuildContext context) {
    if (Theme.of(context).brightness != Brightness.dark) return false;
    if (backgroundColor == null) return false;
    const adaptiveLightBackgroundValues = <int>{
      0xFFF0F5F3,
      0xFFF2F4F3,
      0xFFF4F8FB,
      0xFFF5F5F5,
    };
    return adaptiveLightBackgroundValues.contains(backgroundColor!.toARGB32());
  }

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
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: useLightIcons
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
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
          topOffset: viewPad.top,
          bottomOffset: bottomSafe,
        );

        final resolvedForeground = _resolveStatusBarForegroundColor(context);
        final overlayStyle = _overlayStyleFor(context);
        final bodyTopPadding = shouldShowMockStatusBar
            ? (44 * scaleY).clamp(38.0, 48.0)
            : 0.0;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: Scaffold(
            extendBody: true,
            backgroundColor: Colors.transparent,
            body: SizedBox.expand(
              child: Material(
                color: Colors.transparent,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (decoration != null || backgroundColor != null)
                      Positioned.fill(
                        child: Container(
                          decoration: decoration,
                          color: decoration == null
                              ? (_shouldUseDarkScaffoldBackground(context)
                                    ? AppColors.darkBackground
                                    : (backgroundColor ??
                                          Theme.of(
                                            context,
                                          ).scaffoldBackgroundColor))
                              : null,
                        ),
                      ),
                    Positioned.fill(
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: bodyTopPadding,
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

class FabricatorFullBleedRouteBody extends StatelessWidget {
  const FabricatorFullBleedRouteBody({
    super.key,
    required this.backdrop,
    required this.child,
  });

  final Color backdrop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: ColoredBox(color: backdrop)),
        child,
      ],
    );
  }
}

class FabricatorStackedNavLayout {
  FabricatorStackedNavLayout._();

  static EdgeInsets scrollBottomOnly(
    BuildContext context,
    ResponsivePageData data,
  ) => EdgeInsets.only(bottom: data.fabricatorNavOverlayHeight(context));
}

class FabricatorStackedRouteWithBottomChrome extends StatelessWidget {
  const FabricatorStackedRouteWithBottomChrome({
    super.key,
    required this.backdrop,
    required this.main,
    required this.bottom,
  });

  final Color backdrop;
  final Widget main;
  final Widget bottom;

  @override
  Widget build(BuildContext context) {
    return FabricatorFullBleedRouteBody(
      backdrop: backdrop,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: main),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Material(
              type: MaterialType.transparency,
              child: bottom,
            ),
          ),
        ],
      ),
    );
  }
}
