import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerNotificationPage extends StatelessWidget {
  const HomeOwnerNotificationPage({super.key});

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
                data.sx(32),
                data.sy(59),
                data.sx(32),
                bottomNavHeight + data.sy(14),
              ),
              child: Column(
                children: [
                  _buildTopBar(context, data),
                  SizedBox(height: data.sy(30)),
                  Expanded(
                    child: ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => SizedBox(height: data.sy(20)),
                      itemBuilder: (context, index) => _NotificationCard(
                        data: data,
                        item: _items[index],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _NotificationBottomNav(data: data),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return SizedBox(
      height: data.sy(30).clamp(28.0, 34.0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            'Notification',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: data.sp(16).clamp(14.0, 18.0),
              height: 1.0,
              color: const Color(0xFF4A5565),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: () => Navigator.of(context).maybePop(),
              borderRadius: BorderRadius.circular(data.sr(10)),
              child: Container(
                width: data.sr(27).clamp(24.0, 27.0),
                height: data.sr(27).clamp(24.0, 27.0),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF4A5565)),
                  borderRadius: BorderRadius.circular(data.sr(10)),
                ),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: data.sr(13).clamp(11.0, 13.0),
                  color: const Color(0xFF4A5565),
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
        color: Colors.white.withOpacity(0.7),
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

class _NotificationBottomNav extends StatelessWidget {
  const _NotificationBottomNav({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: data.sy(64).clamp(58.0, 68.0),
      padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(data.sr(16))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NotificationNavItem(
            label: 'Home',
            svgAsset: 'assets/images/bottom_nav_home_icon.svg',
            active: false,
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerInterface,
            ),
          ),
          _NotificationNavItem(
            label: 'Estimates',
            svgAsset: 'assets/images/bottom_nav_estimates_icon.svg',
            active: false,
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerEstimates,
            ),
          ),
          _NotificationNavItem(
            label: 'Projects',
            svgAsset: 'assets/images/bottom_nav_projects_icon.svg',
            active: false,
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerProjects,
            ),
          ),
          _NotificationNavItem(
            label: 'Notification',
            svgAsset: 'assets/images/bottom_nav_notification_icon.svg',
            active: true,
          ),
          _NotificationNavItem(
            label: 'Profile',
            svgAsset: 'assets/images/bottom_nav_profile_icon.svg',
            active: false,
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerProfile,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationNavItem extends StatelessWidget {
  const _NotificationNavItem({
    required this.label,
    required this.svgAsset,
    this.active = false,
    this.onTap,
  });

  final String label;
  final String svgAsset;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: label == 'Profile'
                ? Icon(
                    active ? Icons.person : Icons.person_outline,
                    size: 20,
                    color: active ? AppColors.primaryGrStart : const Color(0xFF9A9A9A),
                  )
                : label == 'Notification'
                ? Icon(
                    active
                        ? Icons.notifications
                        : Icons.notifications_none_outlined,
                    size: 20,
                    color: active ? AppColors.primaryGrStart : const Color(0xFF9A9A9A),
                  )
                : SvgPicture.asset(
                    svgAsset,
                    fit: BoxFit.contain,
                    colorFilter: ColorFilter.mode(
                      active ? AppColors.primaryGrStart : const Color(0xFF9A9A9A),
                      BlendMode.srcIn,
                    ),
                  ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: active ? AppColors.primaryGrStart : const Color(0xFF9A9A9A),
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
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
