import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/projects/application/usecases/load_homeowner_projects_usecase.dart';
import 'package:app/features/projects/application/usecases/watch_homeowner_projects_usecase.dart';
import 'package:app/features/projects/data/repositories/firestore_homeowner_projects_repository.dart';
import 'package:app/features/projects/domain/entities/homeowner_project.dart';
import 'package:app/features/projects/presentation/cubit/homeowner_projects_cubit.dart';
import 'package:app/features/projects/presentation/widgets/home_owner_bid_project_summary_card.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class HomeownerProjectsPage extends StatelessWidget {
  const HomeownerProjectsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = FirestoreHomeownerProjectsRepository.instance;
    return BlocProvider(
      create: (_) => HomeownerProjectsCubit(
        WatchHomeownerProjectsUseCase(repository),
        LoadHomeownerProjectsUseCase(repository),
      ),
      child: const _HomeownerProjectsView(),
    );
  }
}

class _HomeownerProjectsView extends StatefulWidget {
  const _HomeownerProjectsView();

  @override
  State<_HomeownerProjectsView> createState() => _HomeownerProjectsViewState();
}

class _HomeownerProjectsViewState extends State<_HomeownerProjectsView> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static final _pkrFmt = NumberFormat('#,##0', 'en_PK');

  bool _showClosedProjects = false;
  String? _activeHomeownerId;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backdrop = isDark ? const Color(0xFF050505) : AppColors.background;
    final segmentedBackground = isDark
        ? const Color(0xFF2F2F2F)
        : const Color(0xFFE8E8E8);
    final segmentedIdleText = isDark
        ? AppColors.darkText
        : const Color(0xFF0A0A0A);
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: Colors.transparent,
      statusBarBackgroundColor: backdrop,
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      resizeToAvoidBottomInset: false,
      builder: (context, data) {
        final isTabletLayout = data.width >= 900;
        final contentWidth = homeOwnerConstrainedContentWidth(
          data,
          phoneWidthFactor: 0.92,
          tabletWidthFactor: 0.64,
          minWidth: 320.0,
          maxWidth: 540.0,
        );
        final tabletGridWidth = homeOwnerConstrainedContentWidth(
          data,
          tabletWidthFactor: 0.86,
          minWidth: 700.0,
          maxWidth: 980.0,
        );
        final effectiveContentWidth = isTabletLayout
            ? tabletGridWidth
            : contentWidth;
        final effectiveHorizontalInset =
            ((data.width - effectiveContentWidth) / 2).clamp(16.0, 72.0);
        final toggleWidth = isTabletLayout
            ? math.min(effectiveContentWidth, 420.0)
            : effectiveContentWidth;

        return HomeOwnerFullBleedRouteBody(
          backdrop: backdrop,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              effectiveHorizontalInset,
              data.sy(59),
              effectiveHorizontalInset,
              0,
            ),
            child: Column(
              children: [
                _buildTopBar(context, data),
                SizedBox(height: data.sy(20)),
                SizedBox(
                  width: toggleWidth,
                  child: _ProjectsSegmentedControl(
                    data: data,
                    showClosedProjects: _showClosedProjects,
                    segmentedBackground: segmentedBackground,
                    segmentedIdleText: segmentedIdleText,
                    onToggle: (showClosed) {
                      setState(() => _showClosedProjects = showClosed);
                    },
                  ),
                ),
                SizedBox(height: data.sy(16)),
                Expanded(
                  child: StreamBuilder<String?>(
                    stream: HomeownerAuthSessionUseCase.instance
                        .authenticatedUserChanges
                        .map((user) => user?.uid),
                    initialData:
                        HomeownerAuthSessionUseCase
                            .instance
                            .authenticatedUser
                            ?.uid,
                    builder: (context, authSnap) {
                      if (authSnap.hasError) {
                        return _ProjectsMessageView(
                          data: data,
                          message: 'Could not verify sign-in.',
                        );
                      }
                      final uid = authSnap.data;
                      if (authSnap.connectionState == ConnectionState.waiting &&
                          (uid == null || uid.isEmpty)) {
                        return _ProjectsLoadingView(data: data);
                      }

                      if (uid == null || uid.isEmpty) {
                        _activeHomeownerId = null;
                        return _ProjectsMessageView(
                          data: data,
                          message:
                              'Sign in to see projects you posted to the Marketplace.',
                        );
                      }

                      if (_activeHomeownerId != uid) {
                        _activeHomeownerId = uid;
                        context.read<HomeownerProjectsCubit>().start(uid);
                      }

                      return BlocBuilder<
                        HomeownerProjectsCubit,
                        HomeownerProjectsState
                      >(
                        builder: (context, state) {
                          if (state.loading && state.projects.isEmpty) {
                            return _ProjectsLoadingView(data: data);
                          }
                          if (state.error.isNotEmpty &&
                              state.projects.isEmpty) {
                            return _ProjectsMessageView(
                              data: data,
                              message:
                                  'Could not load projects. Check your connection and try again.',
                            );
                          }

                          final visible = state.projects
                              .where((project) {
                                return _showClosedProjects
                                    ? !project.isOpen
                                    : project.isOpen;
                              })
                              .toList(growable: false);

                          if (visible.isEmpty) {
                            return _ProjectsMessageView(
                              data: data,
                              message: _showClosedProjects
                                  ? 'No closed projects yet.'
                                  : 'No open projects. Post an estimate to the Marketplace to list it here for 7 days.',
                            );
                          }

                          final bottomPad =
                              data.homeOwnerShellNavOverlayHeight(context) +
                              data.sy(8);
                          if (isTabletLayout) {
                            return GridView.builder(
                              clipBehavior: Clip.hardEdge,
                              physics: const ClampingScrollPhysics(),
                              padding: EdgeInsets.only(bottom: bottomPad),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: data.sx(16),
                                    mainAxisSpacing: data.sy(16),
                                    mainAxisExtent: data
                                        .sy(336)
                                        .clamp(320.0, 370.0),
                                  ),
                              itemCount: visible.length,
                              itemBuilder: (context, index) {
                                return _FeatureProjectSummaryCard(
                                  data: data,
                                  project: visible[index],
                                  showClosedTab: _showClosedProjects,
                                );
                              },
                            );
                          }

                          return ListView.separated(
                            clipBehavior: Clip.hardEdge,
                            physics: const ClampingScrollPhysics(),
                            padding: EdgeInsets.only(bottom: bottomPad),
                            itemCount: visible.length,
                            separatorBuilder: (_, _) =>
                                SizedBox(height: data.sy(14)),
                            itemBuilder: (context, index) {
                              return _FeatureProjectSummaryCard(
                                data: data,
                                project: visible[index],
                                showClosedTab: _showClosedProjects,
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: 'My Projects',
      onBack: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
          return;
        }
        final shell = tryReadHomeOwnerDashboardShellHost(context);
        if (shell != null) {
          shell.selectHomeOwnerMainTab(0);
          return;
        }
        Navigator.of(
          context,
        ).pushReplacementNamed(AppRouter.homeOwnerInterface);
      },
    );
  }
}

class _ProjectsSegmentedControl extends StatelessWidget {
  const _ProjectsSegmentedControl({
    required this.data,
    required this.showClosedProjects,
    required this.segmentedBackground,
    required this.segmentedIdleText,
    required this.onToggle,
  });

  final ResponsivePageData data;
  final bool showClosedProjects;
  final Color segmentedBackground;
  final Color segmentedIdleText;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: segmentedBackground,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(
          color: isDark ? const Color(0xFF343434) : const Color(0xFFE5E7EB),
        ),
      ),
      padding: EdgeInsets.all(data.sr(3)),
      child: Row(
        children: [
          Expanded(
            child: _ProjectsSegmentedButton(
              data: data,
              selected: !showClosedProjects,
              label: 'Open Projects',
              idleTextColor: segmentedIdleText,
              onTap: () => onToggle(false),
            ),
          ),
          Expanded(
            child: _ProjectsSegmentedButton(
              data: data,
              selected: showClosedProjects,
              label: 'Close Projects',
              idleTextColor: segmentedIdleText,
              onTap: () => onToggle(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectsSegmentedButton extends StatelessWidget {
  const _ProjectsSegmentedButton({
    required this.data,
    required this.selected,
    required this.label,
    required this.idleTextColor,
    required this.onTap,
  });

  final ResponsivePageData data;
  final bool selected;
  final String label;
  final Color idleTextColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: data.sy(42).clamp(38.0, 44.0),
      decoration: BoxDecoration(
        gradient: selected ? AppColors.primaryGrGradient : null,
        borderRadius: BorderRadius.circular(data.sr(12)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(data.sr(12)),
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : idleTextColor,
              fontSize: data.sp(14).clamp(12.0, 14.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _ProjectsLoadingView extends StatelessWidget {
  const _ProjectsLoadingView({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: HomeOwnerStackedNavLayout.scrollBottomOnly(context, data),
      child: const Center(
        child: CircularProgressIndicator(color: Color(0xFF4C8F70)),
      ),
    );
  }
}

class _ProjectsMessageView extends StatelessWidget {
  const _ProjectsMessageView({required this.data, required this.message});

  final ResponsivePageData data;
  final String message;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mutedText = isDark
        ? AppColors.darkMutedText
        : const Color(0xFF8C95A3);
    return Padding(
      padding: HomeOwnerStackedNavLayout.scrollBottomOnly(context, data),
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: data.sx(24)),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedText,
              fontSize: data.sp(14).clamp(12.0, 14.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureProjectSummaryCard extends StatelessWidget {
  const _FeatureProjectSummaryCard({
    required this.data,
    required this.project,
    required this.showClosedTab,
  });

  final ResponsivePageData data;
  final HomeownerProject project;
  final bool showClosedTab;

  @override
  Widget build(BuildContext context) {
    return HomeOwnerBidProjectSummaryCard(
      data: data,
      projectData: project.rawData,
      projectId: project.id,
      bidCountOverride: project.bidCount,
      budgetFormatter: _HomeownerProjectsViewState._pkrFmt,
      showClosedTab: showClosedTab,
    );
  }
}
