import 'dart:math' as math;
import 'package:app/app/router/app_router.dart';
import 'package:app/core/auth/homeowner_auth_access.dart';
import 'package:app/core/auth/homeowner_auth_gate.dart';
import 'package:app/core/home_owner/embedded_svg_picture.dart';
import 'package:app/core/home_owner/saved_estimates_store.dart';
import 'package:app/core/home_owner/saved_projects_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_nav_bar_metrics.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

enum HomeOwnerNavTab { home, saved, projects, profile }

/// Bottom indices: 0 Home, 1 Saved, 2 Projects, 3 Profile.
typedef HomeOwnerBottomNavTabCallback = void Function(int index);

/// Stacked (non–main-shell) routes that float this bar over a mint sheet should use
/// [HomeOwnerStackedRouteWithBottomChrome] + [HomeOwnerStackedNavLayout.scrollBottomOnly]
/// on scrollables to match [HomeOwnerMainShell].
class HomeOwnerBottomNav extends StatelessWidget {
  const HomeOwnerBottomNav({
    super.key,
    required this.data,
    required this.activeTab,
    required this.onTabSelected,
    this.includeBottomInset = true,
    this.disableActiveState = false,

    /// When true, bottom padding uses the larger of [MediaQuery.viewPadding] and
    /// [MediaQuery.padding] (with a fallback to [ResponsivePageData.bottomOffset])
    /// instead of
    /// [ResponsivePageData.pinnedChromeBottomInset], which applies an extra height
    /// share floor and can leave too much empty space above the home indicator
    /// when the bar is already aligned with the screen bottom (e.g. shell).
    this.useViewPaddingBottomInset = false,
  });

  final ResponsivePageData data;
  final HomeOwnerNavTab activeTab;
  final HomeOwnerBottomNavTabCallback onTabSelected;
  final bool includeBottomInset;
  final bool disableActiveState;
  final bool useViewPaddingBottomInset;

  /// For screens that show this bar outside [HomeOwnerMainShell] (e.g. notifications,
  /// estimate summaries). Replaces the current route with the dashboard shell on the
  /// selected tab (same behavior as the previous in-widget navigation).
  static Future<void> navigateToDashboardTab(
    BuildContext context,
    int index,
  ) async {
    final nav = Navigator.of(context);
    switch (index.clamp(0, 3)) {
      case 0:
        nav.pushReplacementNamed(AppRouter.homeOwnerInterface);
        break;
      case 1:
        if (!HomeownerAuthGate.isAuthenticated) {
          await HomeownerAuthGate.requireAuth(
            context,
            intent: const HomeownerAuthIntent(
              routeName: AppRouter.homeOwnerEstimates,
              fallbackRouteName: AppRouter.homeOwnerInterface,
            ),
            message:
                'Sign up or log in with OTP to open your saved estimates and synced items.',
          );
          return;
        }
        SavedEstimatesStore.instance.clearGlow();
        nav.pushReplacementNamed(AppRouter.homeOwnerEstimates);
        break;
      case 2:
        if (!HomeownerAuthGate.isAuthenticated) {
          await HomeownerAuthGate.requireAuth(
            context,
            intent: const HomeownerAuthIntent(
              routeName: AppRouter.homeOwnerProjects,
              fallbackRouteName: AppRouter.homeOwnerInterface,
            ),
            message:
                'Sign up or log in with OTP to manage projects and marketplace activity.',
          );
          return;
        }
        SavedProjectsStore.instance.clearGlow();
        nav.pushReplacementNamed(AppRouter.homeOwnerProjects);
        break;
      case 3:
        if (!HomeownerAuthGate.isAuthenticated) {
          await HomeownerAuthGate.requireAuth(
            context,
            intent: const HomeownerAuthIntent(
              routeName: AppRouter.homeOwnerProfile,
              fallbackRouteName: AppRouter.homeOwnerInterface,
            ),
            message:
                'Sign up or log in with OTP to open profile, settings, and account tools.',
          );
          return;
        }
        final prev = ModalRoute.of(context)?.settings.name;
        final returnTo =
            (prev != null &&
                prev.isNotEmpty &&
                prev != AppRouter.homeOwnerProfile)
            ? prev
            : AppRouter.homeOwnerInterface;
        nav.pushReplacementNamed(
          AppRouter.homeOwnerProfile,
          arguments: {AppRouter.homeOwnerProfilePopRouteKey: returnTo},
        );
        break;
    }
  }

  double _resolveBottomInset(BuildContext context) {
    if (!includeBottomInset) return 0.0;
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
    final isTablet = data.width >= 700;
    // Inset from screen sides + fully rounded (not edge-to-edge full width).
    final targetBarWidth = isTablet
        ? math.min(360.0, data.width - 32.0)
        : data.width - (data.sx(20).clamp(16.0, 32.0) * 2);
    // No upper cap on tablet so the bar can actually shrink to [targetBarWidth]
    // (~half width) instead of being held near full width by a clamped inset.
    final horizontal = math.max(16.0, (data.width - targetBarWidth) / 2);
    final barRadius = data.sr(28).clamp(22.0, 34.0);
    // System gesture inset: reserve space only — no extra opaque fill. The app shell
    // and [SystemUiOverlayStyle] (transparent nav) let content show through edge-to-edge.
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.only(left: horizontal, right: horizontal),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
              borderRadius: BorderRadius.all(Radius.circular(barRadius)),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? const Color(0x33000000)
                      : const Color(0x140F172A),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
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
                    padding: EdgeInsets.symmetric(horizontal: data.sx(6)),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: _BottomNavItem(
                              label: 'Home',
                              svgAsset:
                                  'assets/images/bottom_nav_home_icon.svg',
                              active:
                                  !disableActiveState &&
                                  activeTab == HomeOwnerNavTab.home,
                              onTap: () => onTabSelected(0),
                              data: data,
                            ),
                          ),
                          Expanded(
                            child: ValueListenableBuilder<bool>(
                              valueListenable: SavedEstimatesStore
                                  .instance
                                  .estimatesGlowListenable,
                              builder: (context, showGlow, _) {
                                return _BottomNavItem(
                                  label: 'Saved',
                                  svgAsset:
                                      'assets/images/bottom_nav_estimates_icon.svg',
                                  active:
                                      !disableActiveState &&
                                      activeTab == HomeOwnerNavTab.saved,
                                  showGlow:
                                      showGlow &&
                                      (disableActiveState ||
                                          activeTab != HomeOwnerNavTab.saved),
                                  onTap: () => onTabSelected(1),
                                  data: data,
                                );
                              },
                            ),
                          ),
                          Expanded(
                            child: ValueListenableBuilder<bool>(
                              valueListenable: SavedProjectsStore
                                  .instance
                                  .projectsGlowListenable,
                              builder: (context, showGlow, _) {
                                return _BottomNavItem(
                                  label: 'Projects',
                                  svgAsset:
                                      'assets/images/bottom_nav_projects_icon.svg',
                                  active:
                                      !disableActiveState &&
                                      activeTab == HomeOwnerNavTab.projects,
                                  showGlow:
                                      showGlow &&
                                      (disableActiveState ||
                                          activeTab !=
                                              HomeOwnerNavTab.projects),
                                  onTap: () => onTabSelected(2),
                                  data: data,
                                );
                              },
                            ),
                          ),
                          Expanded(
                            child: _BottomNavItem(
                              label: 'Profile',
                              svgAsset:
                                  'assets/images/bottom_nav_profile_icon.svg',
                              active:
                                  !disableActiveState &&
                                  activeTab == HomeOwnerNavTab.profile,
                              onTap: () => onTabSelected(3),
                              data: data,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (includeBottomInset && bottomInset > 0.5)
          SizedBox(width: double.infinity, height: bottomInset),
      ],
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.label,
    required this.svgAsset,
    required this.active,
    required this.onTap,
    required this.data,
    this.showGlow = false,
  });

  final String label;
  final String svgAsset;
  final bool active;
  final VoidCallback onTap;
  final bool showGlow;
  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    final side = homeOwnerNavIconSide(data.sr);
    // Slightly smaller than body copy so the bar feels lighter (icons unchanged).
    final labelSize = data.sy(8).clamp(6.0, 9.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inactive = isDark ? AppColors.darkMutedText : const Color(0xFF9A9A9A);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: EdgeInsets.all(showGlow ? 3 : 0),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: showGlow
                  ? [
                      BoxShadow(
                        color: AppColors.primaryGrStart.withValues(alpha: 0.35),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: side,
                  height: side,
                  child: EmbeddedSvgPicture.asset(
                    svgAsset,
                    fit: BoxFit.contain,
                    colorFilter: ColorFilter.mode(
                      active ? AppColors.primaryGrStart : inactive,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
                SizedBox(height: data.sy(3).clamp(2.0, 4.0)),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: active ? AppColors.primaryGrStart : inactive,
                    fontSize: labelSize,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
