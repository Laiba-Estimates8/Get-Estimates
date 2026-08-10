import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';

import 'package:app/shared/presentation/home_owner_nav_bar_metrics.dart';

typedef ResponsivePageBuilder =
    Widget Function(BuildContext context, ResponsivePageData data);

double homeOwnerTabletInset(
  ResponsivePageData data, {
  double phoneInset = 16,
  double tabletWidthFactor = 0.9,
  double minInset = 16,
  double maxInset = 72,
  double maxContentWidth = 860,
}) {
  if (data.width < 700) {
    return data.sx(phoneInset).clamp(minInset, maxInset).toDouble();
  }
  final contentWidth = (data.width * tabletWidthFactor).clamp(
    320.0,
    maxContentWidth,
  );
  return ((data.width - contentWidth) / 2).clamp(minInset, maxInset).toDouble();
}

double homeOwnerConstrainedContentWidth(
  ResponsivePageData data, {
  double phoneWidthFactor = 0.92,
  double tabletWidthFactor = 0.9,
  double minWidth = 320,
  double maxWidth = 860,
}) {
  final factor = data.width < 700 ? phoneWidthFactor : tabletWidthFactor;
  return (data.width * factor).clamp(minWidth, maxWidth).toDouble();
}

class ResponsivePageData {
  const ResponsivePageData({
    required this.width,
    required this.height,
    required this.scaleX,
    required this.scaleY,
    required this.topOffset,
    required this.bottomOffset,
    this.keyboardBottomInset = 0,
  });

  final double width;
  final double height;
  final double scaleX;
  final double scaleY;
  final double topOffset;
  final double bottomOffset;

  /// Height of the software keyboard when open ([MediaQuery.viewInsets.bottom]).
  final double keyboardBottomInset;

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
      homeOwnerNavBarContentHeight(sy) + pinnedChromeBottomInset;

  /// Bottom inset so scroll/content clears [HomeOwnerBottomNav] when it uses
  /// [ResponsivePageData.pinnedChromeBottomInset] (shell / default).
  double get stackedHomeOwnerNavContentBottomPad =>
      homeOwnerBottomNavOuterHeight;

  /// Bottom inset for scroll views that sit above a pinned
  /// [HomeOwnerProgressChromeFooter] with default [useViewPaddingBottomInset] true
  /// (same total height as [HomeOwnerBottomNav] on stacked routes).
  double stackedProgressChromeContentBottomPad(BuildContext context) =>
      homeOwnerShellNavOverlayHeight(context) +
      (keyboardBottomInset > 0.5 ? keyboardBottomInset + sy(12) : 0);

  /// Legacy API: previously added extra slack; now aliases [homeOwnerShellNavOverlayHeight].
  double stackedHomeOwnerNavShellBottomPad(BuildContext context) =>
      homeOwnerShellNavOverlayHeight(context) +
      (keyboardBottomInset > 0.5 ? keyboardBottomInset + sy(12) : 0);

  /// Outer height of [HomeOwnerBottomNav] with [HomeOwnerBottomNav.useViewPaddingBottomInset]
  /// true (main shell + stacked dashboard routes). Matches the painted bar, not extra slack.
  double homeOwnerShellNavOverlayHeight(BuildContext context) {
    final navH = homeOwnerNavBarContentHeight(sy);
    final viewBottom = MediaQuery.viewPaddingOf(context).bottom;
    final paddingBottom = MediaQuery.paddingOf(context).bottom;
    final gestureBottom = MediaQuery.systemGestureInsetsOf(context).bottom;
    final reportedBottom = math.max(
      math.max(viewBottom, paddingBottom),
      gestureBottom,
    );
    final inset = reportedBottom > 0.5 ? reportedBottom : bottomOffset;
    return navH + inset;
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
    final bottomSafe = reportedBottom > 1.0 ? reportedBottom : pctFallback;

    return ResponsivePageData(
      width: width,
      height: height,
      scaleX: scaleX,
      scaleY: scaleY,
      topOffset: viewPad.top,
      bottomOffset: bottomSafe,
      keyboardBottomInset: MediaQuery.viewInsetsOf(context).bottom,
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
    this.opaqueScaffoldBackground = false,

    /// When false (default), the scaffold body stays full-screen so hero/gradient
    /// backgrounds do not shift when the keyboard opens. Lift form cards with
    /// [ResponsivePageData.keyboardBottomInset] instead. Set true only for chat
    /// composers that need the scaffold to shrink (e.g. [HomeOwnerLiveChatPage]).
    this.resizeToAvoidBottomInset = false,
  });

  final double designWidth;
  final double designHeight;
  final ResponsivePageBuilder builder;
  final Color? backgroundColor;
  final Decoration? decoration;
  final Color? statusBarBackgroundColor;
  final Color? statusBarForegroundColor;

  /// Paint the scaffold itself with [backgroundColor] for routes presented over
  /// another shell. Full-bleed routes keep the historical transparent scaffold.
  final bool opaqueScaffoldBackground;
  final bool resizeToAvoidBottomInset;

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
    // Use resolved foreground (explicit [statusBarForegroundColor] or inferred from
    // scene) so a light [backgroundColor] does not override white status icons
    // on a dark, full-bleed hero (e.g. homeowner home).
    final foreground = _resolveStatusBarForegroundColor(context);
    final background = statusBarBackgroundColor ?? Colors.transparent;
    // True => we need light/white system glyphs (dark app bar). False => dark icons (light app bar).
    // Match Flutter’s built-ins: [SystemUiOverlayStyle.dark] = dark icons for light UIs;
    // [SystemUiOverlayStyle.light] = light icons for dark UIs. (Names refer to *icon* tone.)
    final useLightStatusIcons = foreground.computeLuminance() > 0.5;
    return SystemUiOverlayStyle(
      statusBarColor: background,
      statusBarIconBrightness: useLightStatusIcons
          ? Brightness.light
          : Brightness.dark,
      statusBarBrightness: useLightStatusIcons
          ? Brightness.dark
          : Brightness.light,
      systemStatusBarContrastEnforced: false,
      // Keep system nav bar transparent on every [ResponsivePage] (otherwise Android
      // can show an opaque default grey when only status bar fields are set).
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: useLightStatusIcons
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
        final bottomSafe = reportedBottom > 1.0 ? reportedBottom : pctFallback;

        final data = ResponsivePageData(
          width: width,
          height: height,
          scaleX: scaleX,
          scaleY: scaleY,
          topOffset: viewPad.top,
          bottomOffset: bottomSafe,
          keyboardBottomInset: MediaQuery.viewInsetsOf(context).bottom,
        );

        final resolvedForeground = _resolveStatusBarForegroundColor(context);
        final overlayStyle = _overlayStyleFor(context);
        final bodyTopPadding = shouldShowMockStatusBar
            ? (44 * scaleY).clamp(38.0, 48.0)
            : 0.0;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: Scaffold(
            // Let body paint edge-to-edge behind transparent system bars; pairs with
            // [HomeOwnerFullBleedRouteBody] on stacked routes.
            extendBody: true,
            resizeToAvoidBottomInset: resizeToAvoidBottomInset,
            // Opaque [backgroundColor] on [Scaffold] (Material 3) can read as a second
            // layer behind a floating [HomeOwnerBottomNav] / [HomeOwnerProgressChromeFooter],
            // unlike [HomeOwnerMainShell] where the shell is transparent. Paint the
            // scene only in the body [Container] below (full-bleed) so it matches the home tab.
            backgroundColor: opaqueScaffoldBackground
                ? (backgroundColor ?? Theme.of(context).scaffoldBackgroundColor)
                : Colors.transparent,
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
                              ? (backgroundColor ??
                                    Theme.of(context).scaffoldBackgroundColor)
                              : null,
                        ),
                      ),
                    Positioned.fill(
                      child: Padding(
                        padding: EdgeInsets.only(top: bodyTopPadding),
                        child: SizedBox.expand(child: builder(context, data)),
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
