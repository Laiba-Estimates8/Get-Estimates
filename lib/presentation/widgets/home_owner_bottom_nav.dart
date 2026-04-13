import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/saved_estimates_store.dart';
import 'package:app/core/home_owner/saved_projects_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum HomeOwnerNavTab { home, estimates, projects, notification, profile }

class HomeOwnerBottomNav extends StatelessWidget {
  const HomeOwnerBottomNav({
    super.key,
    required this.data,
    required this.activeTab,
    this.includeBottomInset = true,
    this.disableActiveState = false,
  });

  final ResponsivePageData data;
  final HomeOwnerNavTab activeTab;
  final bool includeBottomInset;
  final bool disableActiveState;

  @override
  Widget build(BuildContext context) {
    final navHeight = data.sy(64).clamp(58.0, 68.0);
    final bottomInset = includeBottomInset ? data.pinnedChromeBottomInset : 0.0;
    return Container(
      height: navHeight + bottomInset,
      padding: EdgeInsets.fromLTRB(data.sx(12), 0, data.sx(12), bottomInset),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(data.sr(16))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _BottomNavItem(
            label: 'Home',
            svgAsset: 'assets/images/bottom_nav_home_icon.svg',
            active: !disableActiveState && activeTab == HomeOwnerNavTab.home,
            onTap: () => Navigator.of(
              context,
            ).pushReplacementNamed(AppRouter.homeOwnerInterface),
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
                onTap: () {
                  SavedEstimatesStore.instance.clearGlow();
                  Navigator.of(
                    context,
                  ).pushReplacementNamed(AppRouter.homeOwnerEstimates);
                },
              );
            },
          ),
          ValueListenableBuilder<bool>(
            valueListenable: SavedProjectsStore.instance.projectsGlowListenable,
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
                onTap: () {
                  SavedProjectsStore.instance.clearGlow();
                  Navigator.of(
                    context,
                  ).pushReplacementNamed(AppRouter.homeOwnerProjects);
                },
              );
            },
          ),
          _BottomNavItem(
            label: 'Notification',
            svgAsset: 'assets/images/bottom_nav_notification_icon.svg',
            active:
                !disableActiveState &&
                activeTab == HomeOwnerNavTab.notification,
            onTap: () => Navigator.of(
              context,
            ).pushReplacementNamed(AppRouter.homeOwnerNotification),
          ),
          _BottomNavItem(
            label: 'Profile',
            svgAsset: 'assets/images/bottom_nav_profile_icon.svg',
            active: !disableActiveState && activeTab == HomeOwnerNavTab.profile,
            onTap: () {
              final prev = ModalRoute.of(context)?.settings.name;
              final returnTo =
                  (prev != null &&
                          prev.isNotEmpty &&
                          prev != AppRouter.homeOwnerProfile)
                      ? prev
                      : AppRouter.homeOwnerInterface;
              Navigator.of(context).pushReplacementNamed(
                AppRouter.homeOwnerProfile,
                arguments: {
                  AppRouter.homeOwnerProfilePopRouteKey: returnTo,
                },
              );
            },
          ),
        ],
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
                  : label == 'Notification'
                  ? Icon(
                      active
                          ? Icons.notifications
                          : Icons.notifications_none_outlined,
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
