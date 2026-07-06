import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/presentation/widgets/home_owner_bid_project_summary_card.dart';
import 'package:app/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/presentation/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;

class HomeOwnerProjectsPage extends StatefulWidget {
  const HomeOwnerProjectsPage({super.key});

  @override
  State<HomeOwnerProjectsPage> createState() => _HomeOwnerProjectsPageState();
}

class _HomeOwnerProjectsPageState extends State<HomeOwnerProjectsPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  bool _showClosedProjects = false;

  static final _pkrFmt = NumberFormat('#,##0', 'en_PK');

  /// One-shot [.get] parallel to [snapshots] for stalled listeners.
  String? _bidProjOneShotUid;
  QuerySnapshot<Map<String, dynamic>>? _bidProjOneShot;
  Object? _bidProjOneShotError;
  bool _bidProjOneShotComplete = false;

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
    final mutedText = isDark
        ? AppColors.darkMutedText
        : const Color(0xFF8C95A3);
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
        // [HomeOwnerFullBleedRouteBody] keeps the bottom inset the same mint as
        // the home tab (avoids a grey band under the shell [HomeOwnerBottomNav]).
        return HomeOwnerFullBleedRouteBody(
          backdrop: backdrop,
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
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
                        child: Container(
                          decoration: BoxDecoration(
                            color: segmentedBackground,
                            borderRadius: BorderRadius.circular(data.sr(14)),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF343434)
                                  : const Color(0xFFE5E7EB),
                            ),
                          ),
                          padding: EdgeInsets.all(data.sr(3)),
                          child: Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: data.sy(42).clamp(38.0, 44.0),
                                  decoration: BoxDecoration(
                                    gradient: _showClosedProjects
                                        ? null
                                        : AppColors.primaryGrGradient,
                                    borderRadius: BorderRadius.circular(
                                      data.sr(12),
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(
                                      data.sr(12),
                                    ),
                                    onTap: () => setState(
                                      () => _showClosedProjects = false,
                                    ),
                                    child: Center(
                                      child: Text(
                                        'Open Projects',
                                        style: TextStyle(
                                          color: _showClosedProjects
                                              ? segmentedIdleText
                                              : Colors.white,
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
                                    gradient: _showClosedProjects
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
                                      () => _showClosedProjects = true,
                                    ),
                                    child: Center(
                                      child: Text(
                                        'Close Projects',
                                        style: TextStyle(
                                          color: _showClosedProjects
                                              ? Colors.white
                                              : segmentedIdleText,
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
                      ),
                      SizedBox(height: data.sy(16)),
                      Expanded(
                        child: StreamBuilder<User?>(
                          stream: HomeownerAuthSessionUseCase
                              .instance
                              .authenticatedUserChanges,
                          initialData: HomeownerAuthSessionUseCase
                              .instance
                              .authenticatedUser,
                          builder: (context, authSnap) {
                            if (authSnap.hasError) {
                              return Padding(
                                padding:
                                    HomeOwnerStackedNavLayout.scrollBottomOnly(
                                      context,
                                      data,
                                    ),
                                child: Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: data.sx(24),
                                    ),
                                    child: Text(
                                      'Could not verify sign-in.\n'
                                      '${kDebugMode ? authSnap.error : ''}',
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
                            if (authSnap.connectionState ==
                                ConnectionState.waiting) {
                              return Padding(
                                padding:
                                    HomeOwnerStackedNavLayout.scrollBottomOnly(
                                      context,
                                      data,
                                    ),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xFF4C8F70),
                                  ),
                                ),
                              );
                            }
                            final uid = authSnap.data?.uid;
                            if (uid == null) {
                              if (_bidProjOneShotUid != null) {
                                _bidProjOneShotUid = null;
                                _bidProjOneShot = null;
                                _bidProjOneShotError = null;
                                _bidProjOneShotComplete = false;
                              }
                              return Padding(
                                padding:
                                    HomeOwnerStackedNavLayout.scrollBottomOnly(
                                      context,
                                      data,
                                    ),
                                child: Center(
                                  child: Text(
                                    'Sign in to see projects you posted to the Marketplace.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: mutedText,
                                      fontSize: data.sp(14).clamp(12.0, 14.0),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              );
                            }
                            if (_bidProjOneShotUid != uid) {
                              _bidProjOneShotUid = uid;
                              _bidProjOneShot = null;
                              _bidProjOneShotError = null;
                              _bidProjOneShotComplete = false;
                              FirebaseFirestore.instance
                                  .collection('bid_projects')
                                  .where('homeownerId', isEqualTo: uid)
                                  .get()
                                  .then((s) {
                                    if (mounted && _bidProjOneShotUid == uid) {
                                      setState(() {
                                        _bidProjOneShot = s;
                                        _bidProjOneShotComplete = true;
                                        _bidProjOneShotError = null;
                                      });
                                    }
                                  })
                                  .catchError((e) {
                                    if (mounted && _bidProjOneShotUid == uid) {
                                      setState(() {
                                        _bidProjOneShotError = e;
                                        _bidProjOneShotComplete = true;
                                      });
                                    }
                                  });
                            }
                            return StreamBuilder<
                              QuerySnapshot<Map<String, dynamic>>
                            >(
                              stream: FirebaseFirestore.instance
                                  .collection('bid_projects')
                                  .where('homeownerId', isEqualTo: uid)
                                  .snapshots(),
                              builder: (context, snap) {
                                Widget buildErr(Object? err) {
                                  final extra = (kDebugMode && err != null)
                                      ? (err is FirebaseException
                                            ? '\n$err\n(${err.code})'
                                            : '\n$err')
                                      : '';
                                  return Padding(
                                    padding:
                                        HomeOwnerStackedNavLayout.scrollBottomOnly(
                                          context,
                                          data,
                                        ),
                                    child: Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(data.sx(16)),
                                        child: Text(
                                          'Could not load projects. '
                                          'Check your connection and try again.$extra',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: const Color(0xFF8C95A3),
                                            fontSize: data
                                                .sp(14)
                                                .clamp(12.0, 14.0),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }

                                final oneShot = _bidProjOneShot;
                                final List<
                                  QueryDocumentSnapshot<Map<String, dynamic>>
                                >
                                docs;
                                if (snap.hasData) {
                                  docs = snap.data!.docs;
                                } else if (oneShot != null) {
                                  docs = oneShot.docs;
                                } else {
                                  if (snap.hasError) {
                                    return buildErr(snap.error);
                                  }
                                  if (snap.connectionState ==
                                          ConnectionState.waiting &&
                                      !_bidProjOneShotComplete) {
                                    return Padding(
                                      padding:
                                          HomeOwnerStackedNavLayout.scrollBottomOnly(
                                            context,
                                            data,
                                          ),
                                      child: const Center(
                                        child: CircularProgressIndicator(
                                          color: Color(0xFF4C8F70),
                                        ),
                                      ),
                                    );
                                  }
                                  if (_bidProjOneShotError != null) {
                                    return buildErr(_bidProjOneShotError);
                                  }
                                  docs =
                                      <
                                        QueryDocumentSnapshot<
                                          Map<String, dynamic>
                                        >
                                      >[];
                                }
                                docs.sort((a, b) {
                                  final at = a.data()['createdAt'];
                                  final bt = b.data()['createdAt'];
                                  if (at is Timestamp && bt is Timestamp) {
                                    return bt.compareTo(at);
                                  }
                                  return 0;
                                });
                                final visible = docs.where((doc) {
                                  final open = isHomeOwnerBidProjectListingOpen(
                                    doc.data(),
                                  );
                                  return _showClosedProjects ? !open : open;
                                }).toList();
                                if (visible.isEmpty) {
                                  return Padding(
                                    padding:
                                        HomeOwnerStackedNavLayout.scrollBottomOnly(
                                          context,
                                          data,
                                        ),
                                    child: Center(
                                      child: Text(
                                        _showClosedProjects
                                            ? 'No closed projects yet.'
                                            : 'No open projects. Post an estimate to the Marketplace to list it here for 7 days.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: const Color(0xFF8C95A3),
                                          fontSize: data
                                              .sp(14)
                                              .clamp(12.0, 14.0),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                final bottomPad =
                                    data.homeOwnerShellNavOverlayHeight(
                                      context,
                                    ) +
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
                                      return HomeOwnerBidProjectSummaryCard(
                                        data: data,
                                        doc: visible[index],
                                        showClosedTab: _showClosedProjects,
                                        budgetFormatter: _pkrFmt,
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
                                    return HomeOwnerBidProjectSummaryCard(
                                      data: data,
                                      doc: visible[index],
                                      showClosedTab: _showClosedProjects,
                                      budgetFormatter: _pkrFmt,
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
              ),
            ],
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
