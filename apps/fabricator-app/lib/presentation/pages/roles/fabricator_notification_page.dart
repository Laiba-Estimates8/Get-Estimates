import 'package:app/app/router/app_router.dart';
import 'package:app/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class FabricatorNotificationPage extends StatelessWidget {
  const FabricatorNotificationPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static const _items = [
    _NotificationItemData(
      title: 'Your window estimate #12424 was completed',
      time: '7 mins ago',
      bubbleColor: Color(0xFFDCFCE7),
      iconColor: Color(0xFF4A5565),
    ),
    _NotificationItemData(
      title: 'Your saved estimates show different costs.',
      time: '14 mins ago',
      bubbleColor: Color(0xFFFEFBDA),
      iconColor: Color(0xFFCC7A00),
    ),
    _NotificationItemData(
      title: 'Your window estimate #12424 was completed',
      time: '7 mins ago',
      bubbleColor: Color(0xFFDCFCE7),
      iconColor: Color(0xFF4A5565),
    ),
    _NotificationItemData(
      title: 'Your saved estimates show different costs.',
      time: '14 mins ago',
      bubbleColor: Color(0xFFFEFBDA),
      iconColor: Color(0xFFCC7A00),
    ),
    _NotificationItemData(
      title: 'Your window estimate #12424 was completed',
      time: '7 mins ago',
      bubbleColor: Color(0xFFDCFCE7),
      iconColor: Color(0xFF4A5565),
    ),
    _NotificationItemData(
      title: 'Your saved estimates show different costs.',
      time: '14 mins ago',
      bubbleColor: Color(0xFFFEFBDA),
      iconColor: Color(0xFFCC7A00),
    ),
  ];

  @override
  Widget build(BuildContext context) {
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
                  SizedBox(height: data.sy(30)),
                  Expanded(
                    child: ListView.separated(
                      physics: const ClampingScrollPhysics(),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => SizedBox(height: data.sy(20)),
                      itemBuilder: (context, index) =>
                          _NotificationCard(data: data, item: _items[index]),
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
                activeTab: FabricatorNavTab.home,
                disableActiveState: true,
              ),
            ),
          ],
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
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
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
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.data, required this.item});

  final ResponsivePageData data;
  final _NotificationItemData item;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: data.sy(100).clamp(92.0, 108.0),
      padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
      decoration: BoxDecoration(
        color: Color.fromRGBO(255, 255, 255, 0.7),
        borderRadius: BorderRadius.circular(data.sr(20)),
      ),
      child: Row(
        children: [
          Container(
            width: data.sr(72).clamp(62.0, 72.0),
            height: data.sr(72).clamp(62.0, 72.0),
            decoration: BoxDecoration(
              color: item.bubbleColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.done_all_rounded,
              color: item.iconColor,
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
                  item.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    color: const Color(0xFF1F1F39),
                    height: 1.2,
                  ),
                ),
                SizedBox(height: data.sy(8)),
                Text(
                  item.time,
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: data.sp(12).clamp(10.0, 12.0),
                    color: const Color(0xFFA9A9A9),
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

class _NotificationItemData {
  const _NotificationItemData({
    required this.title,
    required this.time,
    required this.bubbleColor,
    required this.iconColor,
  });

  final String title;
  final String time;
  final Color bubbleColor;
  final Color iconColor;
}
