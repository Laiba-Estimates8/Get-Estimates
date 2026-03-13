import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerProjectsPage extends StatefulWidget {
  const HomeOwnerProjectsPage({super.key});

  @override
  State<HomeOwnerProjectsPage> createState() => _HomeOwnerProjectsPageState();
}

class _HomeOwnerProjectsPageState extends State<HomeOwnerProjectsPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  bool _showClosedProjects = false;

  static const _projects = [
    _ProjectData(title: 'Villa Windows', status: 'Open', windowsText: '8 windows'),
    _ProjectData(title: 'Villa Windows', status: 'Open', windowsText: '8 windows'),
    _ProjectData(title: 'Villa Windows', status: 'Open', windowsText: '8 windows'),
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
                              gradient: _showClosedProjects
                                  ? null
                                  : AppColors.primaryGrGradient,
                              borderRadius: BorderRadius.circular(data.sr(12)),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(data.sr(12)),
                              onTap: () => setState(() => _showClosedProjects = false),
                              child: Center(
                                child: Text(
                                  'Open Projects',
                                  style: TextStyle(
                                    color: _showClosedProjects
                                        ? const Color(0xFF0A0A0A)
                                        : Colors.white,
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
                              gradient: _showClosedProjects
                                  ? AppColors.primaryGrGradient
                                  : null,
                              borderRadius: BorderRadius.circular(data.sr(12)),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(data.sr(12)),
                              onTap: () => setState(() => _showClosedProjects = true),
                              child: Center(
                                child: Text(
                                  'Close Projects',
                                  style: TextStyle(
                                    color: _showClosedProjects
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
                      physics: const BouncingScrollPhysics(),
                      itemCount: _projects.length,
                      separatorBuilder: (_, __) => SizedBox(height: data.sy(14)),
                      itemBuilder: (context, index) {
                        return _ProjectCard(data: data, item: _projects[index]);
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
              child: _ProjectsBottomNav(data: data),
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
            onTap: () => Navigator.of(context).maybePop(),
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
            child: Text(
              'My Projects',
              maxLines: 1,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: data.sp(16).clamp(14.0, 18.0),
                color: const Color(0xFF0A0A0A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.data, required this.item});

  final ResponsivePageData data;
  final _ProjectData item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(data.sr(12)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: data.sr(48),
                height: data.sr(48),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F2F4),
                  borderRadius: BorderRadius.circular(data.sr(10)),
                ),
                child: Icon(
                  Icons.work_outline_rounded,
                  color: const Color(0xFF4A5565),
                  size: data.sr(24),
                ),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: Text(
                  item.title,
                  style: TextStyle(
                    color: const Color(0xFF4A5565),
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                height: data.sy(30).clamp(28.0, 32.0),
                padding: EdgeInsets.symmetric(horizontal: data.sx(10)),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGrGradient,
                  borderRadius: BorderRadius.circular(data.sr(8)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.remove_red_eye_outlined,
                      color: Colors.white,
                      size: data.sr(14),
                    ),
                    SizedBox(width: data.sx(4)),
                    Text(
                      'View',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(12).clamp(10.0, 12.0),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(10)),
          Row(
            children: [
              Container(
                height: data.sy(24).clamp(22.0, 26.0),
                padding: EdgeInsets.symmetric(horizontal: data.sx(10)),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF4C8F70)),
                  borderRadius: BorderRadius.circular(data.sr(10)),
                ),
                child: Center(
                  child: Text(
                    item.status,
                    style: TextStyle(
                      color: const Color(0xFF4C8F70),
                      fontSize: data.sp(12).clamp(10.0, 12.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              SizedBox(width: data.sx(8)),
              Container(
                height: data.sy(24).clamp(22.0, 26.0),
                padding: EdgeInsets.symmetric(horizontal: data.sx(10)),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFD1D5DB)),
                  borderRadius: BorderRadius.circular(data.sr(10)),
                ),
                child: Center(
                  child: Text(
                    item.windowsText,
                    style: TextStyle(
                      color: const Color(0xFF1F1F39),
                      fontSize: data.sp(12).clamp(10.0, 12.0),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(10)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(8),
              vertical: data.sy(10),
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F5F7),
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _metricItem(data, label: 'Responses', value: '12', icon: Icons.chat_bubble_outline),
                _metricItem(data, label: 'Views', value: '45', icon: Icons.remove_red_eye_outlined),
                _metricItem(data, label: 'Posted', value: '2 days ago'),
              ],
            ),
          ),
          SizedBox(height: data.sy(12)),
          Text(
            'Budget: Rs 150,000 - Rs 200,000',
            style: TextStyle(
              color: const Color(0xFF3F7F62),
              fontSize: data.sp(16).clamp(14.0, 18.0),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: data.sy(12)),
          SizedBox(
            width: double.infinity,
            height: data.sy(44).clamp(40.0, 46.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppColors.primaryGrGradient,
                borderRadius: BorderRadius.circular(data.sr(8)),
              ),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.remove_red_eye_outlined,
                      color: Colors.white,
                      size: data.sr(16),
                    ),
                    SizedBox(width: data.sx(8)),
                    Text(
                      'View Bid',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(26).clamp(14.0, 16.0),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricItem(
    ResponsivePageData data, {
    required String label,
    required String value,
    IconData? icon,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF6A7282),
            fontSize: data.sp(12).clamp(10.0, 12.0),
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: data.sy(2)),
        Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: const Color(0xFF4A5565), size: data.sr(16)),
              SizedBox(width: data.sx(4)),
            ],
            Text(
              value,
              style: TextStyle(
                color: const Color(0xFF374151),
                fontSize: data.sp(16).clamp(13.0, 16.0),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProjectsBottomNav extends StatelessWidget {
  const _ProjectsBottomNav({required this.data});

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
          _ProjectsNavItem(
            label: 'Home',
            svgAsset: 'assets/images/bottom_nav_home_icon.svg',
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerInterface,
            ),
          ),
          _ProjectsNavItem(
            label: 'Estimates',
            svgAsset: 'assets/images/bottom_nav_estimates_icon.svg',
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerEstimates,
            ),
          ),
          const _ProjectsNavItem(
            label: 'Projects',
            svgAsset: 'assets/images/bottom_nav_projects_icon.svg',
            active: true,
          ),
          _ProjectsNavItem(
            label: 'Notification',
            svgAsset: 'assets/images/bottom_nav_notification_icon.svg',
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerNotification,
            ),
          ),
          _ProjectsNavItem(
            label: 'Profile',
            svgAsset: 'assets/images/bottom_nav_profile_icon.svg',
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerProfile,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectsNavItem extends StatelessWidget {
  const _ProjectsNavItem({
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

class _ProjectData {
  const _ProjectData({
    required this.title,
    required this.status,
    required this.windowsText,
  });

  final String title;
  final String status;
  final String windowsText;
}
