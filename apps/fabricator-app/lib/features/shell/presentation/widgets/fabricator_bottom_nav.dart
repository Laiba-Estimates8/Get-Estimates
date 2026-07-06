import 'package:go_router/go_router.dart';
import 'dart:math' as math;

import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_intent.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_auth_gate.dart';
import 'package:app/features/estimates/shared/presentation/cubit/saved_estimates_cubit.dart';
import 'package:app/features/estimates/shared/presentation/cubit/saved_projects_cubit.dart';
import 'package:app/shared/widgets/app_coming_soon_sheet.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_nav_bar_metrics.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

enum FabricatorNavTab { home, estimates, bids, projects, profile }

class FabricatorBottomNav extends StatelessWidget {
  const FabricatorBottomNav({
    super.key,
    required this.data,
    required this.activeTab,
    this.includeBottomInset = true,
    this.disableActiveState = false,
    this.useViewPaddingBottomInset = false,
  });

  // Legacy callers still reserve scroll space using a static height value.
  // Use the max content height so the page never under-reserves space.
  static const double height = kFabricatorNavBarContentHeightMax;

  final ResponsivePageData data;
  final FabricatorNavTab activeTab;
  final bool includeBottomInset;
  final bool disableActiveState;
  final bool useViewPaddingBottomInset;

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
    final hasSavedEstimatesCubit = getIt.isRegistered<SavedEstimatesCubit>();
    final hasSavedProjectsCubit = getIt.isRegistered<SavedProjectsCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navHeight = fabricatorNavBarContentHeight(data.sy);
    final bottomInset = _resolveBottomInset(context);
    final horizontal = data.sx(20).clamp(16.0, 32.0);
    final barRadius = data.sr(28).clamp(22.0, 34.0);
    final navColor = isDark ? AppColors.darkSurfaceElevated : Colors.white;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.only(left: horizontal, right: horizontal),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: navColor,
              borderRadius: BorderRadius.all(Radius.circular(barRadius)),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? const Color(0x22000000)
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
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: _BottomNavItem(
                            label: 'Home',
                            svgAsset: 'assets/images/bottom_nav_home_icon.svg',
                            active:
                                !disableActiveState &&
                                activeTab == FabricatorNavTab.home,
                            onTap: () =>
                                context.goNamed(AppRouter.fabricatorInterface),
                            data: data,
                          ),
                        ),
                        Expanded(
                          child: hasSavedEstimatesCubit
                              ? BlocBuilder<
                                  SavedEstimatesCubit,
                                  SavedEstimatesCubitState
                                >(
                                  bloc: getIt<SavedEstimatesCubit>(),
                                  builder: (context, state) {
                                    return _BottomNavItem(
                                      label: 'Saved',
                                      svgAsset:
                                          'assets/images/bottom_nav_estimates_icon.svg',
                                      active:
                                          !disableActiveState &&
                                          activeTab ==
                                              FabricatorNavTab.estimates,
                                      showGlow:
                                          state.showGlow &&
                                          (disableActiveState ||
                                              activeTab !=
                                                  FabricatorNavTab.estimates),
                                      onTap: () async {
                                        await getIt<SavedEstimatesCubit>()
                                            .clearGlow();
                                        if (!context.mounted) return;
                                        showComingSoonSheet(
                                          context,
                                          message:
                                              'Saved items will be available for fabricator users in a future update.',
                                        );
                                      },
                                      data: data,
                                    );
                                  },
                                )
                              : _BottomNavItem(
                                  label: 'Saved',
                                  svgAsset:
                                      'assets/images/bottom_nav_estimates_icon.svg',
                                  active:
                                      !disableActiveState &&
                                      activeTab == FabricatorNavTab.estimates,
                                  onTap: () {
                                    showComingSoonSheet(
                                      context,
                                      message:
                                          'Saved items will be available for fabricator users in a future update.',
                                    );
                                  },
                                  data: data,
                                ),
                        ),
                        Expanded(
                          child: _BottomNavItem(
                            label: 'Bids',
                            svgAsset: 'assets/images/bottom_nav_bids_icon.svg',
                            active:
                                !disableActiveState &&
                                activeTab == FabricatorNavTab.bids,
                            onTap: () async {
                              final result = await FabricatorAuthGate.requireAuth(
                                context,
                                intent: const FabricatorAuthIntent(
                                  routeName: AppRouter.fabricatorProjectBids,
                                ),
                                title: 'Log in to view bids',
                                message:
                                    'Enter your phone number to open project bids and bid chat.',
                              );
                              if (!context.mounted ||
                                  result !=
                                      FabricatorAuthRequirementResult.granted) {
                                return;
                              }
                              context.goNamed(AppRouter.fabricatorProjectBids);
                            },
                            data: data,
                          ),
                        ),
                        Expanded(
                          child: hasSavedProjectsCubit
                              ? BlocBuilder<
                                  SavedProjectsCubit,
                                  SavedProjectsCubitState
                                >(
                                  bloc: getIt<SavedProjectsCubit>(),
                                  builder: (context, state) {
                                    return _BottomNavItem(
                                      label: 'Projects',
                                      svgAsset:
                                          'assets/images/bottom_nav_projects_icon.svg',
                                      active:
                                          !disableActiveState &&
                                          activeTab ==
                                              FabricatorNavTab.projects,
                                      showGlow:
                                          state.showGlow &&
                                          (disableActiveState ||
                                              activeTab !=
                                                  FabricatorNavTab.projects),
                                      onTap: () async {
                                        await getIt<SavedProjectsCubit>()
                                            .clearGlow();
                                        if (!context.mounted) return;
                                        final result = await FabricatorAuthGate
                                            .requireAuth(
                                          context,
                                          intent: const FabricatorAuthIntent(
                                            routeName:
                                                AppRouter.fabricatorProjects,
                                          ),
                                          title: 'Log in to view projects',
                                          message:
                                              'Enter your phone number to view saved and active projects.',
                                        );
                                        if (!context.mounted ||
                                            result !=
                                                FabricatorAuthRequirementResult
                                                    .granted) {
                                          return;
                                        }
                                        context.goNamed(
                                          AppRouter.fabricatorProjects,
                                        );
                                      },
                                      data: data,
                                    );
                                  },
                                )
                              : _BottomNavItem(
                                  label: 'Projects',
                                  svgAsset:
                                      'assets/images/bottom_nav_projects_icon.svg',
                                  active:
                                      !disableActiveState &&
                                      activeTab == FabricatorNavTab.projects,
                                  onTap: () async {
                                    final result =
                                        await FabricatorAuthGate.requireAuth(
                                      context,
                                      intent: const FabricatorAuthIntent(
                                        routeName: AppRouter.fabricatorProjects,
                                      ),
                                      title: 'Log in to view projects',
                                      message:
                                          'Enter your phone number to view saved and active projects.',
                                    );
                                    if (!context.mounted ||
                                        result !=
                                            FabricatorAuthRequirementResult
                                                .granted) {
                                      return;
                                    }
                                    context.goNamed(
                                      AppRouter.fabricatorProjects,
                                    );
                                  },
                                  data: data,
                                ),
                        ),
                        Expanded(
                          child: _BottomNavItem(
                            label: 'Profile',
                            svgAsset:
                                'assets/images/bottom_nav_profile_icon.svg',
                            active:
                                !disableActiveState &&
                                activeTab == FabricatorNavTab.profile,
                            onTap: () {
                              FabricatorAuthGate.requireAuth(
                                context,
                                intent: FabricatorAuthIntent(
                                  routeName: AppRouter.fabricatorProfile,
                                  routeArguments: ProfileRoutePayload(
                                    popRoute: ModalRoute.of(context)
                                                ?.settings
                                                .name !=
                                            AppRouter.fabricatorProfile
                                        ? ModalRoute.of(context)?.settings.name
                                        : AppRouter.fabricatorInterface,
                                  ).toArgumentsMap(),
                                ),
                                title: 'Log in to open your profile',
                                message:
                                    'Enter your phone number to open your fabricator profile and settings.',
                                allowVerificationRequired: true,
                              ).then((result) {
                                if (!context.mounted ||
                                    result !=
                                        FabricatorAuthRequirementResult
                                            .granted) {
                                  return;
                                }
                                final prev = ModalRoute.of(
                                  context,
                                )?.settings.name;
                                final returnTo =
                                    (prev != null &&
                                        prev.isNotEmpty &&
                                        prev != AppRouter.fabricatorProfile)
                                    ? prev
                                    : AppRouter.fabricatorInterface;
                                context.goNamed(
                                  AppRouter.fabricatorProfile,
                                  extra: ProfileRoutePayload(
                                    popRoute: returnTo,
                                  ),
                                );
                              });
                            },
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
    final side = fabricatorNavIconSide(data.sr);
    final labelSize = data.sy(8).clamp(6.0, 9.0);
    final inactive = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkMutedText
        : const Color(0xFF9A9A9A);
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
                  child: SvgPicture.asset(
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
                    fontSize: labelSize,
                    color: active ? AppColors.primaryGrStart : inactive,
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
