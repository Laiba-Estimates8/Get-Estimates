import 'package:app/core/logging/fabricator_logger.dart';
import 'package:go_router/go_router.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_project.dart';
import 'package:app/features/shell/presentation/cubit/fabricator_projects_cubit.dart';
import 'package:app/features/shell/presentation/navigation/fabricator_shell_project_navigation.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_my_project_card.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FabricatorProjectsPage extends StatelessWidget {
  const FabricatorProjectsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  void _handleBack(BuildContext context) {
    final traceId = FabricatorLogger.ensureTraceId('shell-projects');
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      FabricatorLogger.uiAction('shell_projects_back', <String, Object?>{
        'traceId': traceId,
        'feature': 'shell_projects',
        'outcome': 'pop',
      });
      nav.pop();
      return;
    }
    FabricatorLogger.uiAction('shell_projects_back', <String, Object?>{
      'traceId': traceId,
      'feature': 'shell_projects',
      'routeName': AppRouter.fabricatorInterface,
      'outcome': 'goHome',
    });
    context.goNamed(AppRouter.fabricatorInterface);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<FabricatorProjectsCubit>()
        ..clearProjectGlow()
        ..start(),
      child: Builder(
        builder: (context) {
          final isDark = AppColors.isDark(context);
          final canPop = Navigator.of(context).canPop();
          return PopScope(
            canPop: canPop,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop) _handleBack(context);
            },
            child: ResponsivePage(
              designWidth: _designWidth,
              designHeight: _designHeight,
              backgroundColor: AppColors.pageBackground(context),
              statusBarForegroundColor: isDark ? Colors.white : Colors.black,
              builder: (context, data) {
                return BlocBuilder<
                  FabricatorProjectsCubit,
                  FabricatorProjectsState
                >(
                  builder: (context, state) {
                    final projects = state.projects;
                    final filter = state.filter;
                    final showChat =
                        filter == FabricatorProjectFilter.accepted ||
                        filter == FabricatorProjectFilter.pending;
                    return FabricatorStackedRouteWithBottomChrome(
                      backdrop: AppColors.pageBackground(context),
                      main: Padding(
                        padding: EdgeInsets.fromLTRB(
                          data.sx(16),
                          data.sy(59),
                          data.sx(16),
                          0,
                        ),
                        child: Column(
                          children: [
                            _buildTopBar(context, data),
                            SizedBox(height: data.sy(18)),
                            _ProjectFilterBar(data: data, filter: filter),
                            SizedBox(height: data.sy(12)),
                            Expanded(
                              child: _ProjectsBody(
                                data: data,
                                state: state,
                                projects: projects,
                                showChat: showChat,
                              ),
                            ),
                          ],
                        ),
                      ),
                      bottom: FabricatorBottomNav(
                        data: data,
                        activeTab: FabricatorNavTab.projects,
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return FabricatorBackTitleHeaderRow(
      data: data,
      title: 'My Projects',
      onBack: () => _handleBack(context),
    );
  }
}

extension on FabricatorProjectFilter {
  String get label {
    switch (this) {
      case FabricatorProjectFilter.accepted:
        return 'Active';
      case FabricatorProjectFilter.pending:
        return 'Pending';
      case FabricatorProjectFilter.rejected:
        return 'Rejected';
    }
  }
}

class _ProjectFilterBar extends StatelessWidget {
  const _ProjectFilterBar({required this.data, required this.filter});

  final ResponsivePageData data;
  final FabricatorProjectFilter filter;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.softSurfaceFor(context),
        borderRadius: BorderRadius.circular(data.sr(14)),
      ),
      padding: EdgeInsets.all(data.sr(3)),
      child: Row(
        children: [
          for (final item in FabricatorProjectFilter.values)
            Expanded(
              child: _ProjectFilterTab(
                data: data,
                active: filter == item,
                label: item.label,
                onTap: () =>
                    context.read<FabricatorProjectsCubit>().setFilter(item),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProjectFilterTab extends StatelessWidget {
  const _ProjectFilterTab({
    required this.data,
    required this.active,
    required this.label,
    required this.onTap,
  });

  final ResponsivePageData data;
  final bool active;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: data.sy(42).clamp(38.0, 44.0),
      decoration: BoxDecoration(
        gradient: active ? AppColors.primaryGrGradient : null,
        borderRadius: BorderRadius.circular(data.sr(12)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(data.sr(12)),
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : AppColors.textFor(context),
              fontSize: data.sp(14).clamp(12.0, 14.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _ProjectsBody extends StatelessWidget {
  const _ProjectsBody({
    required this.data,
    required this.state,
    required this.projects,
    required this.showChat,
  });

  final ResponsivePageData data;
  final FabricatorProjectsState state;
  final List<FabricatorShellProject> projects;
  final bool showChat;

  @override
  Widget build(BuildContext context) {
    if (state.loading && projects.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF4C8F70)),
      );
    }

    if (state.error != null && projects.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: data.sx(24)),
          child: Text(
            state.error!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.mutedFor(context),
              fontSize: data.sp(14).clamp(12.0, 14.0),
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      physics: const ClampingScrollPhysics(),
      padding: FabricatorStackedNavLayout.scrollBottomOnly(
        context,
        data,
      ).add(EdgeInsets.only(bottom: data.sy(12))),
      itemCount: projects.length,
      separatorBuilder: (_, index) => SizedBox(height: data.sy(14)),
      itemBuilder: (context, index) {
        final item = projects[index];
        return FabricatorMyProjectCard(
          data: data,
          item: item,
          statusLabel: state.filter.label,
          showChat: showChat,
          onChatTap: showChat
              ? () => openFabricatorShellProjectChat(
                  context,
                  project: item,
                  currentUserId: state.currentUserId,
                )
              : null,
        );
      },
    );
  }
}
