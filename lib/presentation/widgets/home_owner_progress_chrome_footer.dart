import 'dart:math' as math;

import 'package:app/presentation/widgets/responsive_page.dart';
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
  final bool useViewPaddingBottomInset;

  double _resolveBottomInset(BuildContext context) {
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
    final navHeight = data.sy(64).clamp(58.0, 68.0);
    final bottomInset = _resolveBottomInset(context);
    return Container(
      height: navHeight + bottomInset,
      padding: EdgeInsets.fromLTRB(data.sx(12), 0, data.sx(12), bottomInset),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(data.sr(16)),
        ),
      ),
      child: SizedBox(
        height: navHeight,
        child: Center(
          child: child,
        ),
      ),
    );
  }
}
