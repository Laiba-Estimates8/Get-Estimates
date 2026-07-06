import 'dart:math' as math;

import 'package:app/shared/widgets/embedded_svg_picture.dart';
import 'package:app/features/estimates/shared/data/stores/saved_estimates_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/projects/data/stores/saved_projects_store.dart';
import 'package:app/features/shell/presentation/navigation/home_owner_nav_tab.dart';
import 'package:app/features/shell/presentation/navigation/home_owner_shell_navigation.dart';
import 'package:app/shared/presentation/home_owner_nav_bar_metrics.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

export 'package:app/features/shell/presentation/navigation/home_owner_nav_tab.dart'
    show HomeOwnerNavTab;

typedef HomeOwnerBottomNavTabCallback = void Function(int index);

class HomeOwnerBottomNav extends StatelessWidget {
  const HomeOwnerBottomNav({
    super.key,
    required this.data,
    required this.activeTab,
    required this.onTabSelected,
    this.includeBottomInset = true,
    this.disableActiveState = false,
    this.useViewPaddingBottomInset = false,
  });

  final ResponsivePageData data;
  final HomeOwnerNavTab activeTab;
  final HomeOwnerBottomNavTabCallback onTabSelected;
  final bool includeBottomInset;
  final bool disableActiveState;
  final bool useViewPaddingBottomInset;

  static Future<void> navigateToDashboardTab(
    BuildContext context,
    int index,
  ) async {
    await HomeOwnerShellNavigation.navigateToDashboardTab(
      context,
      HomeOwnerNavTabX.fromIndex(index),
    );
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
    final targetBarWidth = isTablet
        ? math.min(360.0, data.width - 32.0)
        : data.width - (data.sx(20).clamp(16.0, 32.0) * 2);
    final horizontal = math.max(16.0, (data.width - targetBarWidth) / 2);
    final barRadius = data.sr(28).clamp(22.0, 34.0);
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
                              onTap: () =>
                                  onTabSelected(HomeOwnerNavTab.home.index),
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
                                  onTap: () => onTabSelected(
                                    HomeOwnerNavTab.saved.index,
                                  ),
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
                                  onTap: () => onTabSelected(
                                    HomeOwnerNavTab.projects.index,
                                  ),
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
                              onTap: () =>
                                  onTabSelected(HomeOwnerNavTab.profile.index),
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
