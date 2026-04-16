import 'package:app/app/router/app_router.dart';
import 'package:app/core/fabricator/fabricator_bid_chat_navigation.dart';
import 'package:app/core/fabricator/fabricator_bid_projects_repository.dart';
import 'package:app/core/fabricator/fabricator_project_feed.dart';
import 'package:app/core/fabricator/fabricator_submitted_bids_store.dart';
import 'package:app/core/fabricator/saved_projects_store.dart';
import 'package:app/core/theme/app_colors.dart';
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
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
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
                return Stack(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    data.sx(16),
                    data.sy(59),
                    data.sx(16),
                    bottomNavHeight + data.sy(12),
                  ),
                  child: Column(
                    children: [
                      _buildTopBar(context, data),
                      SizedBox(height: data.sy(18)),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8E8E8),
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
                                            : const Color(0xFF0A0A0A),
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
                                            : const Color(0xFF0A0A0A),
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
                                            : const Color(0xFF0A0A0A),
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
                      SizedBox(height: data.sy(12)),
                      Expanded(
                        child: ListView.separated(
                          physics: const ClampingScrollPhysics(),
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
                                  _filter == _FabricatorProjectFilter.pending &&
                                      FabricatorSubmittedBidsStore.isOpenBidListing(
                                        item.designId,
                                      )
                                  ? () => FabricatorSubmittedBidsStore.instance
                                        .onCustomerAcceptedBid(item.designId)
                                  : null,
                              onChatTap: showChat
                                  ? () {
                                      final name = item.customerName?.trim();
                                      openFabricatorBidVendorChat(
                                        context,
                                        bidProjectId: item.designId,
                                        peerTitle: (name != null && name.isNotEmpty)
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
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: FabricatorBottomNav(
                    data: data,
                    activeTab: FabricatorNavTab.projects,
                  ),
                ),
              ],
            );
          },
        );
          },
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return SizedBox(
      height: data.sy(32).clamp(30.0, 36.0),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
                return;
              }
              Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.fabricatorInterface);
            },
            borderRadius: BorderRadius.circular(data.sr(10)),
            child: Container(
              width: data.sr(27).clamp(24.0, 27.0),
              height: data.sr(27).clamp(24.0, 27.0),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF1F1F39)),
                borderRadius: BorderRadius.circular(data.sr(10)),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: data.sr(13).clamp(11.0, 13.0),
                color: const Color(0xFF1F1F39),
              ),
            ),
          ),
          SizedBox(width: data.sx(10)),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  'My Projects',
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(28).clamp(22.0, 28.0),
                    height: 24 / 28,
                    color: const Color(0xFF0A0A0A),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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
