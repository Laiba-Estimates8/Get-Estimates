import 'package:app/app/router/app_router.dart';
import 'package:app/core/fabricator/fabricator_bid_chat_navigation.dart';
import 'package:app/core/fabricator/fabricator_bid_projects_repository.dart';
import 'package:app/core/fabricator/fabricator_project_feed.dart';
import 'package:app/core/fabricator/fabricator_access.dart';
import 'package:app/core/fabricator/fabricator_support_thread.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class FabricatorMessagesPage extends StatelessWidget {
  const FabricatorMessagesPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _showDummyRowsForVerification = true;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    if (uid.isEmpty) {
      return ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
        backgroundColor: AppColors.pageBackground(context),
        statusBarForegroundColor: isDark ? Colors.white : Colors.black,
        builder: (context, data) {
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
                  const Spacer(),
                  Center(
                    child: Text(
                      'Sign in to view your messages.',
                      style: TextStyle(
                        color: AppColors.textFor(context),
                        fontSize: data.sp(14).clamp(13.0, 16.0),
                      ),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            bottom: FabricatorBottomNav(
              data: data,
              activeTab: FabricatorNavTab.profile,
              disableActiveState: true,
            ),
          );
        },
      );
    }

    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: AppColors.pageBackground(context),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .snapshots(),
          builder: (context, userSnap) {
            final userData = userSnap.data?.data();
            if (userSnap.hasData && !isAllowedFabricatorUser(userData)) {
              return _FabricatorAccessDenied(
                data: data,
                message:
                    'This screen is available for Fabricator accounts only.',
              );
            }

            final supportThreadStream = FirebaseFirestore.instance
                .collection('support_threads')
                .doc(fabricatorSupportThreadDocId(uid))
                .snapshots();
            final myBidsStream = FabricatorBidProjectsRepository.instance
                .watchMyBidProjectCards();

            return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: supportThreadStream,
              builder: (context, supportSnap) {
                final supportData = supportSnap.data?.data();
                final supportThread = _MessagesThread(
                  title: 'Support',
                  sender: 'Get Estimates Team',
                  preview: _supportPreview(supportData),
                  time: _timeLabel(supportData?['updatedAt']),
                  unread: false,
                  unreadCount: 0,
                  onTap: () => Navigator.of(context).pushNamed(
                    AppRouter.fabricatorLiveChat,
                    arguments: {
                      AppRouter.fabricatorPopRouteKey:
                          AppRouter.fabricatorMessages,
                      'mode': 'support',
                    },
                  ),
                );

                return StreamBuilder<List<FabricatorProjectCardData>>(
                  stream: myBidsStream,
                  builder: (context, bidsSnap) {
                    final realBidThreads =
                        bidsSnap.data ?? const <FabricatorProjectCardData>[];
                    final hasBids = realBidThreads.isNotEmpty;
                    final hasSupport = (supportSnap.data?.data() != null);
                    final threads = <_MessagesThread>[
                      supportThread,
                      ..._bidsToMessages(realBidThreads).map(
                        (thread) => thread.copyWith(
                          onTap: () {
                            final peer = thread.sender.trim().isNotEmpty
                                ? thread.sender
                                : 'Customer';
                            openFabricatorBidVendorChat(
                              context,
                              bidProjectId: thread.routeBidProjectId!,
                              peerTitle: peer,
                            );
                          },
                        ),
                      ),
                    ];

                    final shouldShowDummy =
                        _showDummyRowsForVerification &&
                        !hasBids &&
                        !hasSupport;
                    if (shouldShowDummy) {
                      threads.addAll(
                        _dummyThreadsForVerification(
                          context,
                          fallbackBidId: supportSnap.data?.id,
                        ),
                      );
                    }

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
                            SizedBox(height: data.sy(20)),
                            Expanded(
                              child: ListView.separated(
                                padding:
                                    FabricatorStackedNavLayout.scrollBottomOnly(
                                      context,
                                      data,
                                    ).add(EdgeInsets.only(bottom: data.sy(14))),
                                itemCount: threads.length,
                                separatorBuilder: (_, _) =>
                                    SizedBox(height: data.sy(16)),
                                itemBuilder: (context, index) => _MessageCard(
                                  data: data,
                                  item: threads[index],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      bottom: FabricatorBottomNav(
                        data: data,
                        activeTab: FabricatorNavTab.profile,
                        disableActiveState: true,
                      ),
                    );
                  },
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
      title: 'Messages',
      onBack: () {
        final args = ModalRoute.of(context)?.settings.arguments;
        String? popRoute;
        if (args is Map) {
          final route = args[AppRouter.fabricatorPopRouteKey];
          if (route is String && route.isNotEmpty) {
            popRoute = route;
          }
        }
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
          return;
        }
        Navigator.of(
          context,
        ).pushReplacementNamed(popRoute ?? AppRouter.fabricatorProfile);
      },
    );
  }
}

List<_MessagesThread> _bidsToMessages(
  List<FabricatorProjectCardData> projects,
) {
  return projects
      .map(
        (project) => _MessagesThread(
          title: 'Project Chat · ${project.title}',
          sender: project.customerName?.trim().isNotEmpty == true
              ? project.customerName!.trim()
              : project.location,
          preview: project.estimatesText.isNotEmpty
              ? project.estimatesText
              : 'Tap to open conversation',
          time: project.postedAgoText ?? project.dateText,
          unread: false,
          unreadCount: 0,
          routeBidProjectId: project.designId,
          routePeerName: project.customerName?.trim().isNotEmpty == true
              ? project.customerName!.trim()
              : 'Customer',
          onTap: () {},
        ),
      )
      .toList(growable: false);
}

List<_MessagesThread> _dummyThreadsForVerification(
  BuildContext context, {
  String? fallbackBidId,
}) {
  final peer = fallbackBidId ?? 'demo_bid_project';
  return [
    _MessagesThread(
      title: 'Project Chat · Main Gate',
      sender: 'Ali - Demo Vendor',
      preview: 'Sure, I can send updated measurements by this evening.',
      time: '2 min ago',
      unread: true,
      unreadCount: 3,
      onTap: () {
        openFabricatorBidVendorChat(
          context,
          bidProjectId: peer.isNotEmpty ? peer : 'demo_project_id',
          peerTitle: 'Ali - Demo Vendor',
        );
      },
      routeBidProjectId: peer,
      routePeerName: 'Ali - Demo Vendor',
    ),
    _MessagesThread(
      title: 'Customer #A-1021',
      sender: 'Nadia - Demo',
      preview: 'Can you share a progress photo once installation starts?',
      time: '1 hr ago',
      unread: true,
      unreadCount: 1,
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Demo row: replace with real chat thread for production.',
            ),
          ),
        );
      },
      routeBidProjectId: null,
      routePeerName: 'Nadia - Demo',
    ),
  ];
}

String _supportPreview(Map<String, dynamic>? data) {
  final lastMessage = data?['lastMessage']?.toString().trim();
  if (lastMessage == null || lastMessage.isEmpty) {
    return 'Start a support conversation';
  }
  return lastMessage;
}

String _timeLabel(dynamic createdAt) {
  if (createdAt is Timestamp) {
    return DateFormat.jm().format(createdAt.toDate().toLocal());
  }
  if (createdAt is DateTime) {
    return DateFormat.jm().format(createdAt.toLocal());
  }
  return '';
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.data, required this.item});

  final ResponsivePageData data;
  final _MessagesThread item;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final bubble = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : const Color.fromRGBO(255, 255, 255, 0.72);
    return InkWell(
      borderRadius: BorderRadius.circular(data.sr(18)),
      onTap: item.onTap,
      child: Container(
        height: data.sy(92).clamp(88.0, 104.0),
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(14),
          vertical: data.sy(12),
        ),
        decoration: BoxDecoration(
          color: bubble,
          borderRadius: BorderRadius.circular(data.sr(20)),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: data.sr(44).clamp(40.0, 50.0),
              height: data.sr(44).clamp(40.0, 50.0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.primaryGrGradient,
              ),
              child: Icon(
                Icons.mail_outline_rounded,
                color: Colors.white,
                size: data.sr(20),
              ),
            ),
            SizedBox(width: data.sx(14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: data.sp(13).clamp(11.0, 13.0),
                            fontWeight: FontWeight.w600,
                            color: AppColors.textFor(context),
                          ),
                        ),
                      ),
                      if (item.unreadCount > 0)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: data.sx(8),
                            vertical: data.sy(2),
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGrStart,
                            borderRadius: BorderRadius.circular(data.sr(999)),
                          ),
                          child: Text(
                            item.unreadCount.toString(),
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: data.sp(10).clamp(9.0, 10.0),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: data.sy(6)),
                  Text(
                    item.sender,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF6D6D6D),
                      fontSize: data.sp(11).clamp(10.0, 11.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: data.sy(3)),
                  Text(
                    item.preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF6A6A6A),
                      fontSize: data.sp(11).clamp(10.0, 11.0),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: data.sx(10)),
            Text(
              item.time,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF8D8D8D),
                fontSize: data.sp(10).clamp(9.0, 10.0),
                fontWeight: item.unread ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FabricatorAccessDenied extends StatelessWidget {
  const _FabricatorAccessDenied({required this.data, required this.message});

  final ResponsivePageData data;
  final String message;

  @override
  Widget build(BuildContext context) {
    final mutedText = AppColors.isDark(context)
        ? AppColors.darkMutedText
        : const Color(0xFF6A6A6A);

    return FabricatorStackedRouteWithBottomChrome(
      backdrop: AppColors.pageBackground(context),
      main: Padding(
        padding: EdgeInsets.fromLTRB(data.sx(16), data.sy(59), data.sx(16), 0),
        child: Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedText,
              fontSize: data.sp(14).clamp(12.0, 14.0),
            ),
          ),
        ),
      ),
      bottom: FabricatorBottomNav(
        data: data,
        activeTab: FabricatorNavTab.profile,
        disableActiveState: true,
      ),
    );
  }
}

class _MessagesThread {
  const _MessagesThread({
    required this.title,
    required this.sender,
    required this.preview,
    required this.time,
    required this.unread,
    required this.unreadCount,
    required this.onTap,
    this.routeBidProjectId,
    this.routePeerName,
  });

  final String title;
  final String sender;
  final String preview;
  final String time;
  final bool unread;
  final int unreadCount;
  final VoidCallback onTap;
  final String? routeBidProjectId;
  final String? routePeerName;

  _MessagesThread copyWith({
    String? title,
    String? sender,
    String? preview,
    String? time,
    bool? unread,
    int? unreadCount,
    VoidCallback? onTap,
    String? routeBidProjectId,
    String? routePeerName,
  }) {
    return _MessagesThread(
      title: title ?? this.title,
      sender: sender ?? this.sender,
      preview: preview ?? this.preview,
      time: time ?? this.time,
      unread: unread ?? this.unread,
      unreadCount: unreadCount ?? this.unreadCount,
      onTap: onTap ?? this.onTap,
      routeBidProjectId: routeBidProjectId ?? this.routeBidProjectId,
      routePeerName: routePeerName ?? this.routePeerName,
    );
  }
}
