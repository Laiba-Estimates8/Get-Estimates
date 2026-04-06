import 'package:app/app/router/app_router.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeOwnerNotificationPage extends StatefulWidget {
  const HomeOwnerNotificationPage({super.key});

  @override
  State<HomeOwnerNotificationPage> createState() =>
      _HomeOwnerNotificationPageState();
}

class _HomeOwnerNotificationPageState extends State<HomeOwnerNotificationPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  String _formatTimeAgo(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 7) {
      return '${date.day}/${date.month}/${date.year}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} m ago';
    } else {
      return 'Just now';
    }
  }

  Future<void> _markAllAsRead() async {
    final userId =
        FirebaseAuth.instance.currentUser?.uid ?? 'default_homeowner';
    final batch = FirebaseFirestore.instance.batch();
    final snapshot = await FirebaseFirestore.instance
        .collection('notifications')
        .where('targetUserId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    final userId =
        FirebaseAuth.instance.currentUser?.uid ?? 'default_homeowner';

    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        return Stack(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                data.sx(16),
                data.sy(59),
                data.sx(16),
                bottomNavHeight + data.sy(14),
              ),
              child: Column(
                children: [
                  _buildTopBar(context, data),
                  SizedBox(height: data.sy(20)),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('notifications')
                          .where('targetUserId', isEqualTo: userId)
                          .orderBy('createdAt', descending: true)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Center(
                            child: Text('Error loading notifications'),
                          );
                        }
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF4C8F70),
                            ),
                          );
                        }

                        final docs = snapshot.data?.docs ?? [];
                        if (docs.isEmpty) {
                          return Center(
                            child: Text(
                              'No notifications yet',
                              style: TextStyle(
                                color: const Color(0xFF6B7280),
                                fontSize: data.sp(16).clamp(14.0, 18.0),
                              ),
                            ),
                          );
                        }

                        return ListView.separated(
                          physics: const ClampingScrollPhysics(),
                          itemCount: docs.length,
                          separatorBuilder: (_, _) =>
                              SizedBox(height: data.sy(16)),
                          itemBuilder: (context, index) {
                            final doc = docs[index];
                            final Map<String, dynamic> docData =
                                doc.data() as Map<String, dynamic>;

                            final title = docData['title'] ?? 'Notification';
                            final message =
                                docData['message'] ?? docData['body'] ?? '';
                            final timestamp =
                                docData['createdAt'] as Timestamp?;
                            final isRead = docData['isRead'] ?? false;
                            final type = docData['type'] ?? 'info';

                            Color bubbleColor = const Color(0xFFE0F2FE);
                            Color iconColor = const Color(0xFF0369A1);
                            IconData icon = Icons.info_outline_rounded;

                            if (type == 'success' ||
                                title.toLowerCase().contains('completed') ||
                                title.toLowerCase().contains('success')) {
                              bubbleColor = const Color(0xFFDCFCE7);
                              iconColor = const Color(0xFF4A5565);
                              icon = Icons.done_all_rounded;
                            } else if (type == 'warning' ||
                                title.toLowerCase().contains('different') ||
                                title.toLowerCase().contains('cost')) {
                              bubbleColor = const Color(0xFFFEFBDA);
                              iconColor = const Color(0xFFCC7A00);
                              icon = Icons.warning_amber_rounded;
                            }

                            return _NotificationCard(
                              data: data,
                              title: title,
                              message: message,
                              time: _formatTimeAgo(timestamp?.toDate()),
                              bubbleColor: bubbleColor,
                              iconColor: iconColor,
                              icon: icon,
                              isRead: isRead,
                              onTap: () {
                                if (!isRead) {
                                  doc.reference.update({'isRead': true});
                                }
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
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: HomeOwnerBottomNav(
                data: data,
                activeTab: HomeOwnerNavTab.notification,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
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
              SizedBox(height: data.sy(4)),
              InkWell(
                onTap: _markAllAsRead,
                borderRadius: BorderRadius.circular(data.sr(10)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4.0,
                    vertical: 2.0,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Mark all as read',
                        style: TextStyle(
                          fontSize: data.sp(12).clamp(10.0, 12.0),
                          color: const Color(0xFF4C8F70),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(width: data.sx(4)),
                      Icon(
                        Icons.playlist_add_check_rounded,
                        color: const Color(0xFF4C8F70),
                        size: data.sr(20).clamp(18.0, 20.0),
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

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.data,
    required this.title,
    required this.message,
    required this.time,
    required this.bubbleColor,
    required this.iconColor,
    required this.icon,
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
              child: Icon(
                icon,
                color: iconColor,
                size: data.sr(34).clamp(26.0, 34.0),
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
