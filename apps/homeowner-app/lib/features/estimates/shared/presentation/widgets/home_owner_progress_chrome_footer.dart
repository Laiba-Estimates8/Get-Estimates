import 'dart:math' as math;

import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/presentation/home_owner_nav_bar_metrics.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

/// Shared bottom chrome for multi-step homeowner flows (progress dots + actions).
///
/// Uses the same outer height, corner radius, padding, and safe-area inset rules as
/// [HomeOwnerBottomNav] so wizard footers sit flush with the screen bottom like the
/// home tab bar.
class HomeOwnerProgressChromeFooter extends StatelessWidget {
  const HomeOwnerProgressChromeFooter({
    super.key,
    required this.data,
    required this.child,
    this.topGap = 0,

    /// When true (default), bottom padding follows the larger of
    /// [MediaQuery.viewPadding] and [MediaQuery.padding] (same rule as
    /// [ResponsivePageData] / [ResponsivePageData.homeOwnerShellNavOverlayHeight]),
    /// with a fallback to
    /// [ResponsivePageData.bottomOffset] — same as
    /// [HomeOwnerBottomNav.useViewPaddingBottomInset] on stacked routes.
    /// When false, uses [ResponsivePageData.pinnedChromeBottomInset] like the shell
    /// bottom nav.
    this.useViewPaddingBottomInset = true,
  });

  final ResponsivePageData data;
  final Widget child;
  final double topGap;
  final bool useViewPaddingBottomInset;

  double _resolveBottomInset(BuildContext context) {
    // The keyboard already provides a safe lower boundary. Keeping the system
    // gesture inset here would leave the floating bar visibly detached from it.
    if (data.keyboardBottomInset > 0.5) return 0;
    if (useViewPaddingBottomInset) {
      final viewBottom = MediaQuery.viewPaddingOf(context).bottom;
      final paddingBottom = MediaQuery.paddingOf(context).bottom;
      final gestureBottom = MediaQuery.systemGestureInsetsOf(context).bottom;
      final reportedBottom = math.max(
        math.max(viewBottom, paddingBottom),
        gestureBottom,
      );
      if (reportedBottom > 0.5) return reportedBottom;
      return data.bottomOffset;
    }
    return data.pinnedChromeBottomInset;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navHeight = homeOwnerNavBarContentHeight(data.sy);
    final bottomInset = _resolveBottomInset(context);
    final horizontal = data.sx(20).clamp(16.0, 32.0);
    final barRadius = data.sr(28).clamp(22.0, 34.0);
    // Same as [HomeOwnerBottomNav]: system inset is spacing only; no extra opaque fill
    // (transparent nav + edge-to-edge let the page show through under the home indicator).
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (topGap > 0) SizedBox(width: double.infinity, height: topGap),
        Padding(
          padding: EdgeInsets.only(left: horizontal, right: horizontal),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              borderRadius: BorderRadius.all(Radius.circular(barRadius)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x140F172A),
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(barRadius)),
              child: Material(
                color: Colors.transparent,
                child: SizedBox(
                  height: navHeight,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
                    child: Center(child: child),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (bottomInset > 0.5)
          SizedBox(width: double.infinity, height: bottomInset),
      ],
    );
  }
}
