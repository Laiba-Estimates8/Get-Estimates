import 'package:go_router/go_router.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/fabricator/fabricator_bid_chat_navigation.dart';
import 'package:app/core/fabricator/fabricator_bid_projects_repository.dart';
import 'package:app/core/fabricator/fabricator_project_feed.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:app/features/estimates/shared/presentation/cubit/saved_projects_cubit.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_my_project_card.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FabricatorProjectsPage extends StatefulWidget {
  const FabricatorProjectsPage({super.key});

  @override
  State<FabricatorProjectsPage> createState() => _FabricatorProjectsPageState();
}

class _FabricatorProjectsPageState extends State<FabricatorProjectsPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  _FabricatorProjectFilter _filter = _FabricatorProjectFilter.pending;

  void _handleBack(BuildContext context) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
      return;
    }
    context.goNamed(AppRouter.fabricatorInterface);
  }

  @override
  void initState() {
    super.initState();
    getIt<SavedProjectsCubit>().clearGlow();
  }

  @override
  Widget build(BuildContext context) {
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
          return BlocBuilder<SavedProjectsCubit, SavedProjectsCubitState>(
            bloc: getIt<SavedProjectsCubit>(),
            builder: (context, savedState) {
              return StreamBuilder<List<FabricatorProjectCardData>>(
                stream: FabricatorBidProjectsRepository.instance
                    .watchMyBidProjectCards(),
                builder: (context, fsSnap) {
                  final firestoreBids =
                      fsSnap.data ?? const <FabricatorProjectCardData>[];
                  final projects = buildFabricatorProjectFeed(
                    List<SavedProject>.from(savedState.projects),
                    const <FabricatorProjectCardData>[],
                    firestoreBids,
                  ).where((p) => _matchesFilter(p, _filter)).toList();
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
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.softSurfaceFor(context),
                              borderRadius: BorderRadius.circular(data.sr(14)),
                            ),
                            padding: EdgeInsets.all(data.sr(3)),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: data.sy(42).clamp(38.0, 44.0),
                                    decoration: BoxDecoration(
                                      gradient:
                                          _filter ==
                                              _FabricatorProjectFilter.accepted
                                          ? AppColors.primaryGrGradient
                                          : null,
                                      borderRadius: BorderRadius.circular(
                                        data.sr(12),
                                      ),
                                    ),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(
                                        data.sr(12),
                                      ),
                                      onTap: () => setState(
                                        () => _filter =
                                            _FabricatorProjectFilter.accepted,
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Active',
                                          style: TextStyle(
                                            color:
                                                _filter ==
                                                    _FabricatorProjectFilter
                                                        .accepted
                                                ? Colors.white
                                                : AppColors.textFor(context),
                                            fontSize: data
                                                .sp(14)
                                                .clamp(12.0, 14.0),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    height: data.sy(42).clamp(38.0, 44.0),
                                    decoration: BoxDecoration(
                                      gradient:
                                          _filter ==
                                              _FabricatorProjectFilter.pending
                                          ? AppColors.primaryGrGradient
                                          : null,
                                      borderRadius: BorderRadius.circular(
                                        data.sr(12),
                                      ),
                                    ),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(
                                        data.sr(12),
                                      ),
                                      onTap: () => setState(
                                        () => _filter =
                                            _FabricatorProjectFilter.pending,
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Pending',
                                          style: TextStyle(
                                            color:
                                                _filter ==
                                                    _FabricatorProjectFilter
                                                        .pending
                                                ? Colors.white
                                                : AppColors.textFor(context),
                                            fontSize: data
                                                .sp(14)
                                                .clamp(12.0, 14.0),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    height: data.sy(42).clamp(38.0, 44.0),
                                    decoration: BoxDecoration(
                                      gradient:
                                          _filter ==
                                              _FabricatorProjectFilter.rejected
                                          ? AppColors.primaryGrGradient
                                          : null,
                                      borderRadius: BorderRadius.circular(
                                        data.sr(12),
                                      ),
                                    ),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(
                                        data.sr(12),
                                      ),
                                      onTap: () => setState(
                                        () => _filter =
                                            _FabricatorProjectFilter.rejected,
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Rejected',
                                          style: TextStyle(
                                            color:
                                                _filter ==
                                                    _FabricatorProjectFilter
                                                        .rejected
                                                ? Colors.white
                                                : AppColors.textFor(context),
                                            fontSize: data
                                                .sp(14)
                                                .clamp(12.0, 14.0),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: data.sy(12)),
                          Expanded(
                            child: ListView.separated(
                              physics: const ClampingScrollPhysics(),
                              padding:
                                  FabricatorStackedNavLayout.scrollBottomOnly(
                                    context,
                                    data,
                                  ).add(EdgeInsets.only(bottom: data.sy(12))),
                              itemCount: projects.length,
                              separatorBuilder: (_, index) =>
                                  SizedBox(height: data.sy(14)),
                              itemBuilder: (context, index) {
                                final item = projects[index];
                                final showChat =
                                    _filter ==
                                        _FabricatorProjectFilter.accepted ||
                                    _filter == _FabricatorProjectFilter.pending;
                                return FabricatorMyProjectCard(
                                  data: data,
                                  item: item,
                                  statusLabel: _filter.label,
                                  showChat: showChat,
                                  onChatTap: showChat
                                      ? () {
                                          final name = item.customerName
                                              ?.trim();
                                          openFabricatorBidVendorChat(
                                            context,
                                            bidProjectId: item.designId,
                                            peerTitle:
                                                (name != null &&
                                                    name.isNotEmpty)
                                                ? name
                                                : item.title,
                                          );
                                        }
                                      : null,
                                );
                              },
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

  bool _matchesFilter(
    FabricatorProjectCardData data,
    _FabricatorProjectFilter filter,
  ) {
    final s = data.status.trim().toLowerCase();
    if (s.contains('accepted')) {
      return filter == _FabricatorProjectFilter.accepted;
    }
    if (s.contains('rejected')) {
      return filter == _FabricatorProjectFilter.rejected;
    }
    if (s.contains('pending')) {
      return filter == _FabricatorProjectFilter.pending;
    }
    if (s.contains('open')) return filter == _FabricatorProjectFilter.pending;
    if (s.contains('close') || s.contains('closed')) {
      return filter == _FabricatorProjectFilter.rejected;
    }
    return filter == _FabricatorProjectFilter.pending;
  }
}

enum _FabricatorProjectFilter { accepted, pending, rejected }

extension on _FabricatorProjectFilter {
  String get label {
    switch (this) {
      case _FabricatorProjectFilter.accepted:
        return 'Active';
      case _FabricatorProjectFilter.pending:
        return 'Pending';
      case _FabricatorProjectFilter.rejected:
        return 'Rejected';
    }
  }
}
