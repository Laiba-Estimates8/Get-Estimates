import 'package:app/app/router/app_router.dart';
import 'package:app/features/messaging/data/repositories/homeowner_messaging_center.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:flutter/material.dart';

/// Messages hub: support, fabricator quote chats, and project updates shortcut.
class HomeOwnerChatThreadsPage extends StatefulWidget {
  const HomeOwnerChatThreadsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerChatThreadsPage> createState() =>
      _HomeOwnerChatThreadsPageState();
}

class _HomeOwnerChatThreadsPageState extends State<HomeOwnerChatThreadsPage> {
  @override
  void initState() {
    super.initState();
    HomeownerMessagingCenter.instance.ensureStarted();
    HomeownerMessagingCenter.instance.clearChatHeaderUnread();
    HomeownerMessagingCenter.instance.addListener(_onCenter);
  }

  @override
  void dispose() {
    HomeownerMessagingCenter.instance.removeListener(_onCenter);
    super.dispose();
  }

  void _onCenter() {
    if (mounted) setState(() {});
  }

  void _openFabricatorProfile(FabricatorThreadRow row) {
    AppRouter.push(
      context,
      AppRouter.homeOwnerFabricatorProfile,
      arguments: {
        'vendorId': row.vendorId,
        'vendorName': row.peerName,
        'companyName': row.companyName,
        'avatarUrl': row.avatarUrl,
        'bidProjectId': row.bidProjectId,
      },
    );
  }

  void _openFabricatorMessage(FabricatorThreadRow row) {
    final lastId = row.lastMessageDocId;
    if (lastId != null && lastId.isNotEmpty) {
      HomeownerMessagingCenter.instance.acknowledgeFabricatorThreadReadThrough(
        row.bidProjectId,
        row.vendorId,
        lastId,
      );
    }
    AppRouter.push(
      context,
      AppRouter.homeOwnerBidVendorChat,
      arguments: {
        'bidProjectId': row.bidProjectId,
        'vendorId': row.vendorId,
        'peerTitle': row.peerName,
        'companyName': row.companyName,
        'avatarUrl': row.avatarUrl,
      },
    );
  }

  Widget _threadTile({
    required ResponsivePageData data,
    required IconData icon,
    required String title,
    required String preview,
    required String timeLabel,
    required VoidCallback onTap,
    String avatarUrl = '',
    VoidCallback? onAvatarTap,
    VoidCallback? onTitleTap,
    bool titleBold = false,
    bool showUnreadDot = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final timeStyle = TextStyle(
      fontWeight: FontWeight.w400,
      fontSize: data.sp(11).clamp(10.0, 11.0),
      color: isDark ? AppColors.darkMutedText : const Color(0xFF9CA3AF),
    );
    return Material(
      color: isDark ? AppColors.darkSurface : Colors.white,
      borderRadius: BorderRadius.circular(data.sr(14)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(14)),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(14),
            vertical: data.sy(14).clamp(12.0, 16.0),
          ),
          child: Row(
            children: [
              InkWell(
                onTap: onAvatarTap,
                borderRadius: BorderRadius.circular(data.sr(999)),
                child: Container(
                  width: data.sr(48).clamp(44.0, 52.0),
                  height: data.sr(48).clamp(44.0, 52.0),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurfaceElevated
                        : const Color(0xFFF0F5F3),
                    shape: BoxShape.circle,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: avatarUrl.trim().isNotEmpty
                      ? FirestoreImage(
                          uri: avatarUrl.trim(),
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          placeholder: Icon(
                            icon,
                            color: AppColors.primaryGrStart,
                            size: data.sr(24),
                          ),
                        )
                      : Icon(
                          icon,
                          color: AppColors.primaryGrStart,
                          size: data.sr(24),
                        ),
                ),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: onTitleTap,
                            borderRadius: BorderRadius.circular(data.sr(6)),
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: titleBold
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                fontSize: data.sp(14).clamp(13.0, 14.0),
                                color: isDark
                                    ? AppColors.darkText
                                    : const Color(0xFF1F2937),
                              ),
                            ),
                          ),
                        ),
                        if (timeLabel.isNotEmpty || showUnreadDot)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (timeLabel.isNotEmpty)
                                Text(timeLabel, style: timeStyle),
                              if (showUnreadDot)
                                Padding(
                                  padding: EdgeInsets.only(
                                    top: timeLabel.isNotEmpty
                                        ? data.sy(4).clamp(3.0, 6.0)
                                        : 0,
                                  ),
                                  child: Container(
                                    width: data.sr(8).clamp(7.0, 9.0),
                                    height: data.sr(8).clamp(7.0, 9.0),
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryGrStart,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                    SizedBox(height: data.sy(4)),
                    Text(
                      preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w400,
                        fontSize: data.sp(12).clamp(11.0, 12.0),
                        height: 1.35,
                        color: isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final center = HomeownerMessagingCenter.instance;
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          AppRouter.go(context, AppRouter.homeOwnerInterface);
        }
      },
      child: ResponsivePage(
        designWidth: HomeOwnerChatThreadsPage._designWidth,
        designHeight: HomeOwnerChatThreadsPage._designHeight,
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkBackground
            : const Color(0xFFF0F5F3),
        statusBarForegroundColor:
            Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : Colors.black,
        builder: (context, data) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final topRadius = data.sr(24);
          final support = center.supportPreview;
          final fabricators = center.fabricatorThreads;

          final children = <Widget>[];

          if (uid == null) {
            children.add(
              Padding(
                padding: EdgeInsets.all(data.sx(24)),
                child: Text(
                  'Sign in to view your messages.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkMutedText
                        : const Color(0xFF6B7280),
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                  ),
                ),
              ),
            );
          } else {
            children.add(
              _threadTile(
                data: data,
                icon: Icons.support_agent_rounded,
                title: 'Support',
                preview:
                    support?.preview ?? 'Hello! How can we help you today?',
                timeLabel: formatMessageThreadTime(support?.lastAt),
                onTap: () {
                  AppRouter.push(
                    context,
                    AppRouter.homeOwnerLiveChat,
                    arguments: const {'mode': 'support'},
                  );
                },
              ),
            );
            for (final row in fabricators) {
              final unread = center.fabricatorThreadHasUnread(row);
              children.add(
                _threadTile(
                  data: data,
                  icon: Icons.handyman_outlined,
                  avatarUrl: row.avatarUrl,
                  title: row.peerName,
                  preview: '${row.projectLabel} · ${row.preview}',
                  timeLabel: formatMessageThreadTime(row.lastAt),
                  titleBold: unread,
                  showUnreadDot: unread,
                  onAvatarTap: () => _openFabricatorProfile(row),
                  onTitleTap: () => _openFabricatorMessage(row),
                  onTap: () => _openFabricatorMessage(row),
                ),
              );
            }
            children.add(
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('architect_inquiries')
                    .where('homeownerUid', isEqualTo: uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  final inquiries =
                      snapshot.data?.docs.toList() ??
                      <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                  inquiries.sort((a, b) {
                    final aTime = _timestamp(
                      a.data()['lastMessageAt'] ??
                          a.data()['updatedAt'] ??
                          a.data()['createdAt'],
                    );
                    final bTime = _timestamp(
                      b.data()['lastMessageAt'] ??
                          b.data()['updatedAt'] ??
                          b.data()['createdAt'],
                    );
                    return (bTime ?? DateTime.fromMillisecondsSinceEpoch(0))
                        .compareTo(
                          aTime ?? DateTime.fromMillisecondsSinceEpoch(0),
                        );
                  });
                  return Column(
                    children: inquiries.map((doc) {
                      final inquiryData = doc.data();
                      final title =
                          (inquiryData['projectTitle'] ??
                                  'Architecture consultation')
                              .toString();
                      final brief =
                          (inquiryData[inquiryData['lastMessageSenderRole'] ==
                                          'architect'
                                      ? 'architectMessage'
                                      : 'homeownerMessage'] ??
                                  inquiryData['description'] ??
                                  'Conversation with your designer')
                              .toString();
                      final name = (inquiryData['architectName'] ?? 'Designer')
                          .toString();
                      final avatarUrl =
                          (inquiryData['architectAvatarUrl'] ?? '').toString();
                      final unread = inquiryData['homeownerUnread'] == true;
                      void openArchitectProfile() {
                        AppRouter.push(
                          context,
                          AppRouter.homeOwnerArchitectProfile,
                          arguments: {
                            'architectUid': inquiryData['architectUid'],
                            'architectName': name,
                            'avatarUrl': avatarUrl,
                          },
                        );
                      }

                      void openArchitectChat() {
                        AppRouter.push(
                          context,
                          AppRouter.homeOwnerArchitectChat,
                          arguments: {
                            'inquiryId': doc.id,
                            'architectUid': inquiryData['architectUid'],
                            'architectName': name,
                            'architectAvatarUrl': avatarUrl,
                            'homeownerName': name,
                            'projectTitle': title,
                            'brief': (inquiryData['description'] ?? '')
                                .toString(),
                            'createdAt': _timestamp(
                              inquiryData['createdAt'],
                            )?.toIso8601String(),
                          },
                        );
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _threadTile(
                          data: data,
                          icon: Icons.architecture_rounded,
                          avatarUrl: avatarUrl,
                          title: name,
                          preview: '$title · $brief',
                          timeLabel: formatMessageThreadTime(
                            _timestamp(
                              inquiryData['lastMessageAt'] ??
                                  inquiryData['updatedAt'] ??
                                  inquiryData['createdAt'],
                            ),
                          ),
                          titleBold: unread,
                          showUnreadDot: unread,
                          onAvatarTap: openArchitectProfile,
                          onTitleTap: openArchitectChat,
                          onTap: openArchitectChat,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            );
          }

          return Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      homeOwnerTabletInset(data),
                      data.sy(59) + 3,
                      homeOwnerTabletInset(data),
                      0,
                    ),
                    child: HomeOwnerMintMessagesHeaderRow(
                      data: data,
                      title: 'Messages',
                      onBack: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                          return;
                        }
                        AppRouter.go(context, AppRouter.homeOwnerInterface);
                      },
                    ),
                  ),
                  SizedBox(height: data.sy(20)),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(topRadius),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListView.separated(
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          homeOwnerTabletInset(data),
                          data.sy(16),
                          homeOwnerTabletInset(data),
                          data.homeOwnerShellNavOverlayHeight(context),
                        ),
                        itemCount: children.length,
                        separatorBuilder: (context, index) =>
                            SizedBox(height: data.sy(10).clamp(8.0, 12.0)),
                        itemBuilder: (context, index) => children[index],
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: HomeOwnerBottomNav(
                  data: data,
                  activeTab: HomeOwnerNavTab.home,
                  disableActiveState: true,
                  useViewPaddingBottomInset: true,
                  onTabSelected: (i) =>
                      HomeOwnerBottomNav.navigateToDashboardTab(context, i),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  DateTime? _timestamp(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
