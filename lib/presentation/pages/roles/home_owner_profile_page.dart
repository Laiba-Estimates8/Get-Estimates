import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerProfilePage extends StatelessWidget {
  const HomeOwnerProfilePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      builder: (context, data) {
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        return Stack(
          children: [
            Positioned(
              top: data.sy(-8),
              left: 0,
              child: Container(
                width: data.width,
                height: data.sy(445),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.1105, 1],
                    colors: [
                      Color.fromRGBO(0, 0, 0, 0.5),
                      Color.fromRGBO(0, 0, 0, 0),
                    ],
                  ),
                ),
              ),
            ),
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                data.sx(24),
                data.sy(82),
                data.sx(24),
                bottomNavHeight + data.sy(20),
              ),
              child: Column(
                children: [
                  _buildTopBar(context, data),
                  SizedBox(height: data.sy(36)),
                  _buildProfileCard(context, data),
                  SizedBox(height: data.sy(24)),
                  _buildSettingsCard(data),
                  SizedBox(height: data.sy(24)),
                  _buildHelpCard(context, data),
                  SizedBox(height: data.sy(24)),
                  _buildAccountCard(data),
                  SizedBox(height: data.sy(60)),
                  Text(
                    'Get Estimates v1.0.0ia',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  Text(
                    '© 2025 Get Estimates',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _ProfileBottomNav(data: data),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return Row(
      children: [
        InkWell(
          onTap: () => Navigator.of(context).maybePop(),
          borderRadius: BorderRadius.circular(data.sr(10)),
          child: Container(
            width: data.sr(27).clamp(24.0, 27.0),
            height: data.sr(27).clamp(24.0, 27.0),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white),
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: data.sr(13).clamp(11.0, 13.0),
              color: Colors.white,
            ),
          ),
        ),
        SizedBox(width: data.sx(12)),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              'Profile Settings',
              maxLines: 1,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: data.sp(20).clamp(17.0, 22.0),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileCard(BuildContext context, ResponsivePageData data) {
    return _glassCard(
      data: data,
      padding: EdgeInsets.all(data.sx(16).clamp(12.0, 18.0)),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: data.sr(58).clamp(52.0, 60.0),
                height: data.sr(58).clamp(52.0, 60.0),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                  ),
                ),
                child: Center(
                  child: Text(
                    'JD',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: data.sp(20).clamp(16.0, 20.0),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
              SizedBox(width: data.sx(16)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'John Doe',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: data.sp(18).clamp(16.0, 20.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: data.sy(4)),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: data.sx(12),
                        vertical: data.sy(4),
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGrGradient,
                        borderRadius: BorderRadius.circular(data.sr(8)),
                      ),
                      child: Text(
                        'Home Owner',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: data.sp(12).clamp(10.0, 12.0),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRouter.homeOwnerEditProfile),
                borderRadius: BorderRadius.circular(data.sr(8)),
                child: Padding(
                  padding: EdgeInsets.all(data.sr(2)),
                  child: Icon(
                    Icons.edit_outlined,
                    color: Colors.black,
                    size: data.sr(18),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(16)),
          Row(
            children: [
              Icon(Icons.phone_outlined, color: Colors.black, size: data.sr(16)),
              SizedBox(width: data.sx(12)),
              Text(
                '+92 300 1234567',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: data.sp(14).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard(ResponsivePageData data) {
    return _glassCard(
      data: data,
      padding: EdgeInsets.fromLTRB(data.sx(20), data.sy(24), data.sx(20), data.sy(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(data, 'Settings'),
          SizedBox(height: data.sy(16)),
          _rowItem(
            data: data,
            icon: Icons.language,
            title: 'Language',
            subtitle: 'English',
            trailing: Icons.chevron_right,
          ),
        ],
      ),
    );
  }

  Widget _buildHelpCard(BuildContext context, ResponsivePageData data) {
    return _glassCard(
      data: data,
      padding: EdgeInsets.fromLTRB(data.sx(20), data.sy(24), data.sx(20), data.sy(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(data, 'Help & Support'),
          SizedBox(height: data.sy(16)),
          _rowItem(
            data: data,
            icon: Icons.help_outline,
            title: 'FAQ',
            subtitle: 'Frequently asked questions',
            trailing: Icons.chevron_right,
            onTap: () => Navigator.of(context).pushNamed(AppRouter.homeOwnerHelp),
          ),
          Divider(color: Colors.white.withOpacity(0.7), height: data.sy(14)),
          _rowItem(
            data: data,
            icon: Icons.chat_bubble_outline,
            title: 'Contact Support',
            subtitle: 'Get help from our team',
            trailing: Icons.chevron_right,
            onTap: () => Navigator.of(context).pushNamed(AppRouter.homeOwnerLiveChat),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(ResponsivePageData data) {
    return _glassCard(
      data: data,
      radius: data.sr(18),
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _simpleActionRow(
            data: data,
            icon: Icons.logout,
            label: 'Logout',
            labelColor: Colors.black,
          ),
          _simpleActionRow(
            data: data,
            icon: Icons.delete_outline,
            label: 'Delete Account',
            labelColor: Colors.red,
          ),
        ],
      ),
    );
  }

  Widget _glassCard({
    required ResponsivePageData data,
    required Widget child,
    EdgeInsetsGeometry? padding,
    double? radius,
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(radius ?? data.sr(25)),
      ),
      child: child,
    );
  }

  Widget _cardTitle(ResponsivePageData data, String title) {
    return Text(
      title,
      style: TextStyle(
        color: Colors.black,
        fontSize: data.sp(16).clamp(14.0, 16.0),
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _rowItem({
    required ResponsivePageData data,
    required IconData icon,
    required String title,
    required String subtitle,
    required IconData trailing,
    VoidCallback? onTap,
  }) {
    return SizedBox(
      height: data.sy(72).clamp(66.0, 74.0),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(10)),
        child: Row(
          children: [
            Icon(icon, color: Colors.black, size: data.sr(16)),
            SizedBox(width: data.sx(12)),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(trailing, color: Colors.black, size: data.sr(18)),
          ],
        ),
      ),
    );
  }

  Widget _simpleActionRow({
    required ResponsivePageData data,
    required IconData icon,
    required String label,
    required Color labelColor,
  }) {
    return SizedBox(
      width: double.infinity,
      height: data.sy(52).clamp(48.0, 54.0),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
        child: Row(
          children: [
            Icon(icon, color: labelColor, size: data.sr(16)),
            SizedBox(width: data.sx(20)),
            Text(
              label,
              style: TextStyle(
                color: labelColor,
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileBottomNav extends StatelessWidget {
  const _ProfileBottomNav({required this.data});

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
          _ProfileNavItem(
            label: 'Home',
            svgAsset: 'assets/images/bottom_nav_home_icon.svg',
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerInterface,
            ),
          ),
          _ProfileNavItem(
            label: 'Estimates',
            svgAsset: 'assets/images/bottom_nav_estimates_icon.svg',
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerEstimates,
            ),
          ),
          _ProfileNavItem(
            label: 'Projects',
            svgAsset: 'assets/images/bottom_nav_projects_icon.svg',
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerProjects,
            ),
          ),
          _ProfileNavItem(
            label: 'Notification',
            svgAsset: 'assets/images/bottom_nav_notification_icon.svg',
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerNotification,
            ),
          ),
          const _ProfileNavItem(
            label: 'Profile',
            svgAsset: 'assets/images/bottom_nav_profile_icon.svg',
            active: true,
          ),
        ],
      ),
    );
  }
}

class _ProfileNavItem extends StatelessWidget {
  const _ProfileNavItem({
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
