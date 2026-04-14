import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

/// Shared bottom chrome for multi-step homeowner flows (progress dots + actions).
///
/// Uses the same outer height, corner radius, shadow, and safe-area inset pattern
/// as [HomeOwnerBottomNav] so wizard footers align across routes.
class HomeOwnerProgressChromeFooter extends StatelessWidget {
  const HomeOwnerProgressChromeFooter({
    super.key,
    required this.data,
    required this.child,
  });

  final ResponsivePageData data;
  final Widget child;

  /// Inner padding for stepper + trailing actions (matches prior wizard screens).
  static EdgeInsets contentPadding(ResponsivePageData data) {
    return EdgeInsets.fromLTRB(
      data.sx(25),
      0,
      data.sx(12),
      data.pinnedChromeBottomInset,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: data.homeOwnerBottomNavOuterHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(data.sr(16)),
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x266E6BE8), blurRadius: 15),
        ],
      ),
      child: Padding(
        padding: contentPadding(data),
        child: child,
      ),
    );
  }
}
