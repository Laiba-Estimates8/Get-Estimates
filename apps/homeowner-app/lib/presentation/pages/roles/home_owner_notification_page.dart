import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/home_owner_notification_navigation.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerNotificationPage extends StatefulWidget {
  const HomeOwnerNotificationPage({super.key});

  @override
  State<HomeOwnerNotificationPage> createState() =>
      _HomeOwnerNotificationPageState();
}

class _HomeOwnerNotificationPageState extends State<HomeOwnerNotificationPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  // Tracks whether _markAllAsRead is in progress so the button shows a loader.
  bool _markingRead = false;

  /// One-shot [get] in parallel with [snapshots] so a stalled iOS/FlutterFire listener
  /// does not show an endless spinner.
  String? _notifOneShotUid;
  QuerySnapshot? _notifOneShot;
  Object? _notifOneShotError;
  bool _notifOneShotComplete = false;

  String _formatTimeAgo(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 7) {
      return '${date.day}/${date.month}/${date.year}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  Future<void> _markAllAsRead(List<QueryDocumentSnapshot> unreadDocs) async {
    if (unreadDocs.isEmpty || _markingRead) return;
    setState(() => _markingRead = true);
    try {
      // Batch-write in chunks of 500 (Firestore batch limit).
      const chunkSize = 500;
      for (int i = 0; i < unreadDocs.length; i += chunkSize) {
        final batch = FirebaseFirestore.instance.batch();
        final chunk = unreadDocs.skip(i).take(chunkSize);
        for (final doc in chunk) {
          batch.update(doc.reference, {'isRead': true});
        }
        await batch.commit();
      }
    } catch (_) {
      // Silently ignore — the stream will reflect the updated state.
    } finally {
      if (mounted) setState(() => _markingRead = false);
    }
  }

  static const _newBidIconSvg = 'assets/images/notification_new_bid.svg';

  ({
    Color bubble,
    Color icon,
    IconData iconData,
    String? svgAsset,
    bool flipSvg,
  })
  _resolveStyle(String type, String title, String message, String? action) {
    final t = title.toLowerCase();
    final m = message.toLowerCase();

    // Prefer server action so bid styling survives title/body copy changes.
    if (action == 'bid_received' ||
        t.contains('new bid') ||
        m.contains('submitted a bid')) {
      return (
        bubble: const Color(0xFFFFF8E1),
        icon: AppColors.primaryGrStart,
        iconData: Icons.gavel_outlined,
        svgAsset: _newBidIconSvg,
        flipSvg: true,
      );
    }

    if (t.contains('estimate saved') ||
        (t.contains('estimate') && m.contains('my estimates'))) {
      return (
        bubble: const Color(0xFFDCFCE7),
        icon: const Color(0xFF166534),
        iconData: Icons.folder_rounded,
        svgAsset: null,
        flipSvg: false,
      );
    }

    if (t.contains('project posted') ||
        m.contains('marketplace') ||
        m.contains('fabricators can bid')) {
      return (
        bubble: const Color(0xFFE0F2FE),
        icon: const Color(0xFF0369A1),
        iconData: Icons.storefront_outlined,
        svgAsset: null,
        flipSvg: false,
      );
    }

    if (t.contains('quick sign') ||
        t.contains('quick sign-in') ||
        t.contains('safe sign') ||
        t.contains('safe sign-in')) {
      return (
        bubble: const Color(0xFFE8F5E9),
        icon: const Color(0xFF2E7D32),
        iconData: Icons.fingerprint_rounded,
        svgAsset: null,
        flipSvg: false,
      );
    }

    if (type == 'success' || t.contains('completed') || t.contains('success')) {
      return (
        bubble: const Color(0xFFDCFCE7),
        icon: const Color(0xFF166534),
        iconData: Icons.task_alt_rounded,
        svgAsset: null,
        flipSvg: false,
      );
    }
    if (type == 'warning' || t.contains('different') || t.contains('cost')) {
      return (
        bubble: const Color(0xFFFEFBDA),
        icon: const Color(0xFFCC7A00),
        iconData: Icons.warning_amber_rounded,
        svgAsset: null,
        flipSvg: false,
      );
    }
    return (
      bubble: const Color(0xFFE0F2FE),
      icon: const Color(0xFF0369A1),
      iconData: Icons.info_outline_rounded,
      svgAsset: null,
      flipSvg: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      // Scene is painted in [HomeOwnerFullBleedRouteBody] (same as stacked
      // shell routes) so the gesture strip under [HomeOwnerBottomNav] is not
      // the theme / window default grey.
      backgroundColor: Colors.transparent,
      statusBarBackgroundColor: AppColors.background,
      statusBarForegroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      builder: (context, data) {
        // Match [HomeOwnerStackedRouteWithBottomChrome]: [ColoredBox] behind
        // the whole stack + [Material] on nav, like [HomeOwnerMainShell].
        return HomeOwnerFullBleedRouteBody(
          backdrop: AppColors.background,
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              // Wait for Firebase Auth to restore the session before querying
              // Firestore. Using currentUser synchronously in build() can give
              // null on the first frame, causing a fallback UID that the
              // security rules deny.
              Positioned.fill(
                child: StreamBuilder<User?>(
                  stream: FirebaseAuth.instance.authStateChanges(),
                  initialData: FirebaseAuth.instance.currentUser,
                  builder: (context, authSnap) {
                    final syncedUser =
                        authSnap.data ?? FirebaseAuth.instance.currentUser;
                    // Only block on auth when we truly don't have a user yet.
                    // [initialData] + [currentUser] avoids a one-frame spinner for
                    // the common signed-in path.
                    if (authSnap.connectionState == ConnectionState.waiting &&
                        syncedUser == null) {
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          data.sx(16),
                          data.sy(59),
                          data.sx(16),
                          0,
                        ),
                        child: Column(
                          children: [
                            _buildTopBar(context, data, []),
                            SizedBox(height: data.sy(20)),
                            Expanded(
                              child: _notificationListLoadingPlaceholder(
                                context,
                                data,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final userId = syncedUser?.uid;

                    // Not signed in — show a prompt instead of a broken query.
                    if (userId == null) {
                      if (_notifOneShotUid != null) {
                        _notifOneShotUid = null;
                        _notifOneShot = null;
                        _notifOneShotError = null;
                        _notifOneShotComplete = false;
                      }
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          data.sx(16),
                          data.sy(59),
                          data.sx(16),
                          0,
                        ),
                        child: Column(
          children: [
                            _buildTopBar(context, data, []),
                            SizedBox(height: data.sy(20)),
                            Expanded(
                              child: Padding(
                                padding:
                                    HomeOwnerStackedNavLayout.scrollBottomOnly(
                                      context,
                                      data,
                                    ),
                                child: Center(
                                  child: Text(
                                    'Sign in to view notifications',
                                    style: TextStyle(
                                      fontSize: data.sp(15).clamp(13.0, 15.0),
                                      color: const Color(0xFF6B7280),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (_notifOneShotUid != userId) {
                      _notifOneShotUid = userId;
                      _notifOneShot = null;
                      _notifOneShotError = null;
                      _notifOneShotComplete = false;
                      FirebaseFirestore.instance
                          .collection('notifications')
                          .where('targetUserId', isEqualTo: userId)
                          .get()
                          .then((s) {
                            if (mounted && _notifOneShotUid == userId) {
                              setState(() {
                                _notifOneShot = s;
                                _notifOneShotComplete = true;
                                _notifOneShotError = null;
                              });
                            }
                          })
                          .catchError((e) {
                            if (mounted && _notifOneShotUid == userId) {
                              setState(() {
                                _notifOneShotError = e;
                                _notifOneShotComplete = true;
                              });
                            }
                          });
                    }

                    // Query without orderBy to avoid requiring a composite
                    // Firestore index. Results are sorted client-side.
                    return StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('notifications')
                          .where('targetUserId', isEqualTo: userId)
                          .snapshots(),
                      builder: (context, snapshot) {
                        final oneShot = _notifOneShot;
                        final List<QueryDocumentSnapshot> rawDocs;
                        if (snapshot.hasData) {
                          rawDocs = snapshot.data!.docs;
                        } else if (oneShot != null) {
                          rawDocs = oneShot.docs;
                        } else {
                          if (snapshot.hasError) {
                            rawDocs = [];
                          } else if (snapshot.connectionState ==
                                  ConnectionState.waiting &&
                              !_notifOneShotComplete) {
                            rawDocs = [];
                          } else if (_notifOneShotError != null) {
                            rawDocs = [];
                          } else {
                            rawDocs = [];
                          }
                        }
                        final docs = [...rawDocs]
                          ..sort((a, b) {
                            final aTs =
                                (a.data() as Map<String, dynamic>)['createdAt']
                                    as Timestamp?;
                            final bTs =
                                (b.data() as Map<String, dynamic>)['createdAt']
                                    as Timestamp?;
                            if (aTs == null && bTs == null) return 0;
                            if (aTs == null) return 1;
                            if (bTs == null) return -1;
                            return bTs.compareTo(aTs);
                          });

                        if (kDebugMode && !snapshot.hasData) {
                          debugPrint(
                            'NotificationPage: stream waiting=${snapshot.connectionState} '
                            'oneShot=$oneShot getErr=$_notifOneShotError',
                          );
                        }

                        final unreadDocs = docs
                            .where(
                              (d) =>
                                  ((d.data()
                                          as Map<String, dynamic>)['isRead'] ??
                                      false) ==
                                  false,
                            )
                            .toList();

                        return Padding(
              padding: EdgeInsets.fromLTRB(
                data.sx(16),
                data.sy(59),
                data.sx(16),
                            0,
              ),
              child: Column(
                children: [
                              _buildTopBar(context, data, unreadDocs),
                              SizedBox(height: data.sy(20)),
                  Expanded(
                                child: _buildBody(
                                  context,
                                  data,
                                  snapshot,
                                  docs,
                                  userId,
                    ),
                  ),
                ],
                          ),
                        );
                      },
                    );
                  },
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
                child: Material(
                  type: MaterialType.transparency,
              child: HomeOwnerBottomNav(
                data: data,
                    activeTab: HomeOwnerNavTab.home,
                    disableActiveState: true,
                    useViewPaddingBottomInset: true,
                    onTabSelected: (i) =>
                        HomeOwnerBottomNav.navigateToDashboardTab(context, i),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    ResponsivePageData data,
    AsyncSnapshot<QuerySnapshot> snapshot,
    List<QueryDocumentSnapshot> docs,
    String userId,
  ) {
    final scrollNavPad = HomeOwnerStackedNavLayout.scrollBottomOnly(
      context,
      data,
    );

    if (snapshot.connectionState == ConnectionState.waiting &&
        docs.isEmpty &&
        !_notifOneShotComplete) {
      return _notificationListLoadingPlaceholder(context, data);
    }

    if (docs.isEmpty && (snapshot.hasError || _notifOneShotError != null)) {
      return Padding(
        padding: scrollNavPad,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: data.sr(48).clamp(40.0, 52.0),
                color: const Color(0xFFD1D5DB),
              ),
              SizedBox(height: data.sy(16)),
              Text(
                'Could not load notifications',
                style: TextStyle(
                  fontSize: data.sp(15).clamp(13.0, 15.0),
                  color: const Color(0xFF6B7280),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: data.sy(6)),
              Text(
                'Check your connection and try again',
                style: TextStyle(
                  fontSize: data.sp(13).clamp(11.0, 13.0),
                  color: const Color(0xFF9CA3AF),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (docs.isEmpty) {
      return Padding(
        padding: scrollNavPad,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: data.sr(52).clamp(44.0, 56.0),
                color: const Color(0xFFD1D5DB),
              ),
              SizedBox(height: data.sy(14)),
              Text(
                'No notifications yet',
                style: TextStyle(
                  fontSize: data.sp(16).clamp(14.0, 16.0),
                  color: const Color(0xFF6B7280),
                  fontWeight: FontWeight.w500,
              ),
            ),
          ],
          ),
        ),
      );
    }

    return ListView.separated(
      physics: const ClampingScrollPhysics(),
      padding: scrollNavPad,
      itemCount: docs.length,
      separatorBuilder: (_, _) => SizedBox(height: data.sy(12)),
      itemBuilder: (context, index) {
        final doc = docs[index];
        final docData = doc.data() as Map<String, dynamic>;

        final title = (docData['title'] ?? 'Notification').toString();
        final message = (docData['message'] ?? docData['body'] ?? '')
            .toString();
        final timestamp = docData['createdAt'] as Timestamp?;
        final isRead = (docData['isRead'] ?? false) as bool;
        final type = (docData['type'] ?? 'info').toString();
        final action = docData['action']?.toString();

        final style = _resolveStyle(type, title, message, action);

        return _NotificationCard(
          data: data,
          title: title,
          message: message,
          time: _formatTimeAgo(timestamp?.toDate()),
          bubbleColor: style.bubble,
          iconColor: style.icon,
          icon: style.iconData,
          svgAsset: style.svgAsset,
          flipSvgAsset: style.flipSvg,
          isRead: isRead,
          onTap: () async {
            if (!isRead) {
              try {
                await doc.reference.update({'isRead': true});
              } catch (_) {}
            }
            if (!context.mounted) return;
            await navigateFromHomeOwnerNotificationData(
              context,
              userId: userId,
              data: docData,
            );
          },
        );
      },
    );
  }

  /// Matches list layout height so swap to real notifications does not jump.
  static Widget _notificationListLoadingPlaceholder(
    BuildContext context,
    ResponsivePageData data,
  ) {
    final scrollNavPad =
        HomeOwnerStackedNavLayout.scrollBottomOnly(context, data);
    return ListView.separated(
      physics: const ClampingScrollPhysics(),
      padding: scrollNavPad,
      itemCount: 6,
      separatorBuilder: (_, _) => SizedBox(height: data.sy(12)),
      itemBuilder: (context, _) => _NotificationSkeletonTile(data: data),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    ResponsivePageData data,
    List<QueryDocumentSnapshot> unreadDocs,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
                return;
              }
              Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.homeOwnerInterface);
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
          SizedBox(width: data.sx(12)),
          Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  'Notification',
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(28).clamp(22.0, 28.0),
                    height: 24 / 28,
                    color: const Color(0xFF0A0A0A),
                  ),
                ),
              ),
              SizedBox(height: data.sy(6)),
              // Right-aligned under title; brush + label. Only when unread exist.
              if (unreadDocs.isNotEmpty)
                InkWell(
                  onTap: _markingRead ? null : () => _markAllAsRead(unreadDocs),
                  borderRadius: BorderRadius.circular(data.sr(10)),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: data.sx(4),
                      vertical: data.sy(2),
                    ),
                    child: _markingRead
                        ? SizedBox(
                            width: data.sr(18),
                            height: data.sr(18),
                            child: const Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: Color(0xFF4C8F70),
                              ),
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Icon(
                                Icons.brush_rounded,
                                size: data.sr(17).clamp(15.0, 19.0),
                                color: const Color(0xFF4C8F70),
                              ),
                              SizedBox(width: data.sx(6)),
                              Text(
                                'Mark all as read',
                                style: TextStyle(
                                  fontSize: data.sp(12).clamp(10.0, 12.0),
                                  color: const Color(0xFF4C8F70),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
              ),
            ),
          ),
        ],
      ),
        ),
      ],
    );
  }
}

class _NotificationSkeletonTile extends StatelessWidget {
  const _NotificationSkeletonTile({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(data.sr(20));
    return Container(
      height: data.sy(100).clamp(92.0, 108.0),
      padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: r,
      ),
      child: Row(
        children: [
          Container(
            width: data.sr(72).clamp(62.0, 72.0),
            height: data.sr(72).clamp(62.0, 72.0),
            decoration: const BoxDecoration(
              color: Color(0xFFE2E8E4),
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: data.sx(18)),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: data.sy(13).clamp(10.0, 14.0),
                  width: data.sx(180).clamp(120.0, 220.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCE3DF),
                    borderRadius: BorderRadius.circular(data.sr(4)),
                  ),
                ),
                SizedBox(height: data.sy(10)),
                Container(
                  height: data.sy(10).clamp(8.0, 12.0),
                  width: double.infinity,
                  margin: EdgeInsets.only(right: data.sx(36)),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8EEEB),
                    borderRadius: BorderRadius.circular(data.sr(4)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.data,
    required this.title,
    required this.message,
    required this.time,
    required this.bubbleColor,
    required this.iconColor,
    required this.icon,
    this.svgAsset,
    this.flipSvgAsset = false,
    required this.isRead,
    required this.onTap,
  });

  final ResponsivePageData data;
  final String title;
  final String message;
  final String time;
  final Color bubbleColor;
  final Color iconColor;
  final IconData icon;

  /// When set, shown instead of [icon] (e.g. new-bid mark).
  final String? svgAsset;

  /// Mirror the SVG horizontally (e.g. gavel facing the other way).
  final bool flipSvgAsset;
  final bool isRead;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(20)),
      child: Container(
      height: data.sy(100).clamp(92.0, 108.0),
      padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
      decoration: BoxDecoration(
          color: isRead
              ? const Color.fromRGBO(255, 255, 255, 0.7)
              : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(20)),
          boxShadow: isRead
              ? []
              : const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
      ),
      child: Row(
        children: [
          Container(
            width: data.sr(72).clamp(62.0, 72.0),
            height: data.sr(72).clamp(62.0, 72.0),
            decoration: BoxDecoration(
                color: bubbleColor,
              shape: BoxShape.circle,
            ),
              child: svgAsset != null
                  ? Padding(
                      padding: EdgeInsets.all(data.sr(16).clamp(12.0, 18.0)),
                      child: Transform.flip(
                        flipX: flipSvgAsset,
                        flipY: false,
                        child: SvgPicture.asset(
                          svgAsset!,
                          fit: BoxFit.contain,
                          allowDrawingOutsideViewBox: true,
                          colorFilter: ColorFilter.mode(
                            iconColor,
                            BlendMode.srcIn,
                          ),
                          errorBuilder: (context, error, stackTrace) => Icon(
                            icon,
                            color: iconColor,
                            size: data.sr(34).clamp(26.0, 34.0),
                          ),
                        ),
                      ),
                    )
                  : Transform.flip(
                      flipX: flipSvgAsset,
                      flipY: false,
            child: Icon(
                        icon,
                        color: iconColor,
              size: data.sr(34).clamp(26.0, 34.0),
                      ),
            ),
          ),
          SizedBox(width: data.sx(18)),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    color: const Color(0xFF1F1F39),
                    height: 1.2,
                  ),
                ),
                  if (message.isNotEmpty) ...[
                    SizedBox(height: data.sy(4)),
                    Text(
                      message,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w400,
                        fontSize: data.sp(12).clamp(10.0, 12.0),
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                SizedBox(height: data.sy(8)),
                Text(
                    time,
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: data.sp(12).clamp(10.0, 12.0),
                    color: const Color(0xFFA9A9A9),
                  ),
                ),
              ],
              ),
            ),
            if (!isRead)
              Container(
                width: data.sr(8),
                height: data.sr(8),
                decoration: const BoxDecoration(
                  color: Color(0xFF4C8F70),
                  shape: BoxShape.circle,
            ),
          ),
        ],
        ),
      ),
    );
  }
}
