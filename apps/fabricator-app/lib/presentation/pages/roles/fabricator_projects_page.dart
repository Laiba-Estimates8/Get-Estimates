import 'package:app/app/router/app_router.dart';
import 'package:app/core/fabricator/fabricator_bid_chat_navigation.dart';
import 'package:app/core/fabricator/fabricator_bid_projects_repository.dart';
import 'package:app/core/fabricator/fabricator_project_feed.dart';
import 'package:app/core/fabricator/fabricator_submitted_bids_store.dart';
import 'package:app/core/fabricator/saved_projects_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/presentation/widgets/fabricator_my_project_card.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class FabricatorProjectsPage extends StatefulWidget {
  const FabricatorProjectsPage({super.key});

  @override
  State<FabricatorProjectsPage> createState() => _FabricatorProjectsPageState();
}

class _FabricatorProjectsPageState extends State<FabricatorProjectsPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  _FabricatorProjectFilter _filter = _FabricatorProjectFilter.pending;

  void _onSavedProjectsChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    SavedProjectsStore.instance.projectsListenable.addListener(
      _onSavedProjectsChanged,
    );
    SavedProjectsStore.instance.clearGlow();
  }

  @override
  void dispose() {
    SavedProjectsStore.instance.projectsListenable.removeListener(
      _onSavedProjectsChanged,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: AppColors.pageBackground(context),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        return StreamBuilder<List<FabricatorProjectCardData>>(
          stream: FabricatorBidProjectsRepository.instance.watchMyBidProjectCards(),
          builder: (context, fsSnap) {
            final firestoreBids = fsSnap.data ?? const <FabricatorProjectCardData>[];
            return ValueListenableBuilder<List<FabricatorProjectCardData>>(
              valueListenable:
                  FabricatorSubmittedBidsStore.instance.projectsListenable,
              builder: (context, submittedFromBid, _) {
                final savedProjects =
                    SavedProjectsStore.instance.projectsListenable.value;
                final projects = buildFabricatorProjectFeed(
                  savedProjects,
                  submittedFromBid,
                  firestoreBids,
                ).where((p) => _matchesFilter(p, _filter)).toList();
                final hasProjects = projects.isNotEmpty;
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
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                                        fontSize: data.sp(14).clamp(12.0, 14.0),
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
                                                _FabricatorProjectFilter.pending
                                            ? Colors.white
                                            : AppColors.textFor(context),
                                        fontSize: data.sp(14).clamp(12.0, 14.0),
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
                                        fontSize: data.sp(14).clamp(12.0, 14.0),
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
                      SizedBox(height: data.sy(14)),
                        Expanded(
                          child: hasProjects
                              ? ListView.separated(
                            physics: const ClampingScrollPhysics(),
                            padding: FabricatorStackedNavLayout.scrollBottomOnly(
                              context,
                              data,
                            ).add(EdgeInsets.only(bottom: data.sy(12))),
                            itemCount: projects.length,
                            separatorBuilder: (_, index) =>
                                SizedBox(height: data.sy(14)),
                            itemBuilder: (context, index) {
                              final item = projects[index];
                              final showChat =
                                  _filter == _FabricatorProjectFilter.accepted ||
                                  _filter == _FabricatorProjectFilter.pending;
                              return FabricatorMyProjectCard(
                                data: data,
                                item: item,
                                statusLabel: _filter.label,
                                showChat: showChat,
                                onCustomerAcceptedBid:
                                    _filter ==
                                                _FabricatorProjectFilter.pending &&
                                            FabricatorSubmittedBidsStore
                                                .isOpenBidListing(item.designId)
                                        ? () => FabricatorSubmittedBidsStore
                                            .instance
                                            .onCustomerAcceptedBid(item.designId)
                                        : null,
                                onChatTap: showChat
                                    ? () {
                                        final name = item.customerName?.trim();
                                        openFabricatorBidVendorChat(
                                          context,
                                          bidProjectId: item.designId,
                                          peerTitle:
                                              (name != null && name.isNotEmpty)
                                              ? name
                                              : item.title,
                                        );
                                      }
                                    : null,
                              );
                            },
                          )
                              : _ProjectsEmptyState(
                                  data: data,
                                  filter: _filter,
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
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return FabricatorBackTitleHeaderRow(
      data: data,
      title: 'My Projects',
      onBack: () {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(
          AppRouter.fabricatorInterface,
          (route) => false,
        );
      },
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

class _ProjectsEmptyState extends StatelessWidget {
  const _ProjectsEmptyState({
    required this.data,
    required this.filter,
  });

  final ResponsivePageData data;
  final _FabricatorProjectFilter filter;

  @override
  Widget build(BuildContext context) {
    final title = switch (filter) {
      _FabricatorProjectFilter.accepted => 'No active projects yet',
      _FabricatorProjectFilter.pending => 'No pending projects yet',
      _FabricatorProjectFilter.rejected => 'No closed projects yet',
    };
    final body = switch (filter) {
      _FabricatorProjectFilter.accepted =>
        'Accepted jobs and ongoing customer work will appear here once your bids are approved.',
      _FabricatorProjectFilter.pending =>
        'Projects under customer review will appear here with the same premium card layout as your live bids.',
      _FabricatorProjectFilter.rejected =>
        'Closed or rejected work records will appear here for easy tracking.',
    };
    return Center(
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(data.sr(22)),
        decoration: BoxDecoration(
          color: AppColors.surfaceFor(context),
          borderRadius: BorderRadius.circular(data.sr(18)),
          border: Border.all(color: AppColors.borderFor(context), width: 0.8),
          boxShadow: [
            BoxShadow(
              color: AppColors.isDark(context)
                  ? const Color(0x14000000)
                  : const Color(0x0A0F172A),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: data.sr(54),
              height: data.sr(54),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGrGradient,
                borderRadius: BorderRadius.circular(data.sr(16)),
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                color: Colors.white,
                size: data.sr(28),
              ),
            ),
            SizedBox(height: data.sy(14)),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textFor(context),
                fontSize: data.sp(18).clamp(16.0, 18.0),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: data.sy(8)),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.mutedFor(context),
                fontSize: data.sp(13).clamp(12.0, 13.0),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
