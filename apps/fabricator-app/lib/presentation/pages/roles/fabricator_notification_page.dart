import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/fabricator_back_title_header_row.dart';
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
    final isDark = AppColors.isDark(context);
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
                SizedBox(height: data.sy(30)),
                Expanded(
                  child: ListView.separated(
                    physics: const ClampingScrollPhysics(),
                    padding: FabricatorStackedNavLayout.scrollBottomOnly(
                      context,
                      data,
                    ).add(EdgeInsets.only(bottom: data.sy(14))),
                    itemCount: _items.length,
                    separatorBuilder: (_, _) => SizedBox(height: data.sy(20)),
                    itemBuilder: (context, index) =>
                        _NotificationCard(data: data, item: _items[index]),
                  ),
                ),
              ],
            ),
          ),
          bottom: FabricatorBottomNav(
            data: data,
            activeTab: FabricatorNavTab.home,
            disableActiveState: true,
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return FabricatorBackTitleHeaderRow(
      data: data,
      title: 'Notification',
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
        ).pushReplacementNamed(popRoute ?? AppRouter.fabricatorInterface);
      },
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.data, required this.item});

  final ResponsivePageData data;
  final _NotificationItemData item;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Container(
      height: data.sy(100).clamp(92.0, 108.0),
      padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurface.withValues(alpha: 0.92)
            : const Color.fromRGBO(255, 255, 255, 0.7),
        borderRadius: BorderRadius.circular(data.sr(20)),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : Colors.transparent,
        ),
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
                    color: AppColors.textFor(context),
                    height: 1.2,
                  ),
                ),
                SizedBox(height: data.sy(8)),
                Text(
                  item.time,
                  style: TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: data.sp(12).clamp(10.0, 12.0),
                    color: AppColors.mutedFor(context),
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
