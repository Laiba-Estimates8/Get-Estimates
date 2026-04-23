import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/saved_estimates_store.dart';
import 'package:app/core/home_owner/saved_projects_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_nav_bar_metrics.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum HomeOwnerNavTab { home, estimates, projects, profile }

/// Bottom indices: 0 Home, 1 Estimates, 2 Projects, 3 Profile.
typedef HomeOwnerBottomNavTabCallback = void Function(int index);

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
  static void navigateToDashboardTab(BuildContext context, int index) {
    final nav = Navigator.of(context);
    switch (index.clamp(0, 3)) {
      case 0:
        nav.pushReplacementNamed(AppRouter.homeOwnerInterface);
        break;
      case 1:
        SavedEstimatesStore.instance.clearGlow();
        nav.pushReplacementNamed(AppRouter.homeOwnerEstimates);
        break;
      case 2:
        SavedProjectsStore.instance.clearGlow();
        nav.pushReplacementNamed(AppRouter.homeOwnerProjects);
        break;
      case 3:
        final prev = ModalRoute.of(context)?.settings.name;
        final returnTo = (prev != null &&
                prev.isNotEmpty &&
                prev != AppRouter.homeOwnerProfile)
            ? prev
            : AppRouter.homeOwnerInterface;
        nav.pushReplacementNamed(
          AppRouter.homeOwnerProfile,
          arguments: {
            AppRouter.homeOwnerProfilePopRouteKey: returnTo,
          },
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
    final navHeight = homeOwnerNavBarContentHeight(data.sy);
    final bottomInset = _resolveBottomInset(context);
    final horizontal = data.sx(20).clamp(16.0, 32.0);
    final barRadius = data.sr(28).clamp(22.0, 34.0);
    return Padding(
      padding: EdgeInsets.only(
        left: horizontal,
        right: horizontal,
        bottom: bottomInset,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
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
                padding: EdgeInsets.symmetric(horizontal: data.sx(6)),
                child: Center(
                  child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _BottomNavItem(
                label: 'Home',
                svgAsset: 'assets/images/bottom_nav_home_icon.svg',
                active:
                    !disableActiveState && activeTab == HomeOwnerNavTab.home,
                onTap: () => onTabSelected(0),
              ),
              ValueListenableBuilder<bool>(
                valueListenable:
                    SavedEstimatesStore.instance.estimatesGlowListenable,
                builder: (context, showGlow, _) {
                  return _BottomNavItem(
                    label: 'Estimates',
                    svgAsset: 'assets/images/bottom_nav_estimates_icon.svg',
                    active:
                        !disableActiveState &&
                        activeTab == HomeOwnerNavTab.estimates,
                    showGlow:
                        showGlow &&
                        (disableActiveState ||
                            activeTab != HomeOwnerNavTab.estimates),
                    onTap: () => onTabSelected(1),
                  );
                },
              ),
              ValueListenableBuilder<bool>(
                valueListenable:
                    SavedProjectsStore.instance.projectsGlowListenable,
                builder: (context, showGlow, _) {
                  return _BottomNavItem(
                    label: 'Projects',
                    svgAsset: 'assets/images/bottom_nav_projects_icon.svg',
                    active:
                        !disableActiveState &&
                        activeTab == HomeOwnerNavTab.projects,
                    showGlow:
                        showGlow &&
                        (disableActiveState ||
                            activeTab != HomeOwnerNavTab.projects),
                    onTap: () => onTabSelected(2),
                  );
                },
              ),
              _BottomNavItem(
                label: 'Profile',
                svgAsset: 'assets/images/bottom_nav_profile_icon.svg',
                active:
                    !disableActiveState && activeTab == HomeOwnerNavTab.profile,
                onTap: () => onTabSelected(3),
              ),
            ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.label,
    required this.svgAsset,
    required this.active,
    required this.onTap,
    this.showGlow = false,
  });

  final String label;
  final String svgAsset;
  final bool active;
  final VoidCallback onTap;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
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
            child: SizedBox(
              width: 20,
              height: 20,
              child: label == 'Profile'
                  ? Icon(
                      active ? Icons.person : Icons.person_outline,
                      size: 20,
                      color: active
                          ? AppColors.primaryGrStart
                          : const Color(0xFF9A9A9A),
                    )
                  : SvgPicture.asset(
                      svgAsset,
                      fit: BoxFit.contain,
                      colorFilter: ColorFilter.mode(
                        active
                            ? AppColors.primaryGrStart
                            : const Color(0xFF9A9A9A),
                        BlendMode.srcIn,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: active
                  ? AppColors.primaryGrStart
                  : const Color(0xFF9A9A9A),
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
