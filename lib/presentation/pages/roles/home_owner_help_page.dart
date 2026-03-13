import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerHelpPage extends StatefulWidget {
  const HomeOwnerHelpPage({super.key});

  @override
  State<HomeOwnerHelpPage> createState() => _HomeOwnerHelpPageState();
}

class _HomeOwnerHelpPageState extends State<HomeOwnerHelpPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  int _expandedIndex = 1;

  static const List<_FaqItem> _faqItems = [
    _FaqItem('How does TaskRabbit work?'),
    _FaqItem(
      'What factors affect the price?',
      answer: 'Our taskers use a timer to track their time on the job.',
    ),
    _FaqItem('What if something goes wrong?'),
    _FaqItem('How do I leave feedback?'),
    _FaqItem('How do I download my bill?'),
    _FaqItem('How to choose a different tasker?'),
  ];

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
          fit: StackFit.expand,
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
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  data.sx(24),
                  data.sy(82),
                  data.sx(24),
                  bottomNavHeight + data.bottomOffset + data.sy(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTopBar(context, data),
                    SizedBox(height: data.sy(28)),
                    InkWell(
                      onTap: () => Navigator.of(context).pushNamed(AppRouter.homeOwnerLiveChat),
                      borderRadius: BorderRadius.circular(data.sr(14)),
                      child: Container(
                        width: double.infinity,
                        height: data.sy(50).clamp(46.0, 52.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(data.sr(14)),
                        ),
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.headset_mic_outlined,
                                color: AppColors.primaryGrStart,
                                size: data.sr(16),
                              ),
                              SizedBox(width: data.sx(8)),
                              Text(
                                'Live chat',
                                style: TextStyle(
                                  color: AppColors.primaryGrStart,
                                  fontWeight: FontWeight.w600,
                                  fontSize: data.sp(14).clamp(12.0, 14.0),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: data.sy(28)),
                    Text(
                      'Common questions',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                      ),
                    ),
                    SizedBox(height: data.sy(10)),
                    ...List.generate(_faqItems.length, (index) {
                      final item = _faqItems[index];
                      final isExpanded = _expandedIndex == index;
                      return Padding(
                        padding: EdgeInsets.only(bottom: data.sy(10)),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _expandedIndex = isExpanded ? -1 : index;
                            });
                          },
                          borderRadius: BorderRadius.circular(data.sr(14)),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.fromLTRB(
                              data.sx(22),
                              data.sy(15),
                              data.sx(18),
                              isExpanded ? data.sy(16) : data.sy(15),
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.85),
                              borderRadius: BorderRadius.circular(data.sr(14)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.w600,
                                          fontSize: data.sp(14).clamp(12.0, 14.0),
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      isExpanded
                                          ? Icons.keyboard_arrow_up_rounded
                                          : Icons.keyboard_arrow_down_rounded,
                                      color: Colors.black,
                                      size: data.sr(22),
                                    ),
                                  ],
                                ),
                                if (isExpanded && item.answer != null) ...[
                                  SizedBox(height: data.sy(10)),
                                  Padding(
                                    padding: EdgeInsets.only(right: data.sx(12)),
                                    child: Text(
                                      item.answer!,
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontWeight: FontWeight.w400,
                                        fontSize: data.sp(14).clamp(12.0, 14.0),
                                        height: 1.6,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _HelpBottomNav(data: data),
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
          child: Text(
            'Help',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: data.sp(28).clamp(22.0, 28.0),
            ),
          ),
        ),
      ],
    );
  }
}

class _FaqItem {
  const _FaqItem(this.title, {this.answer});

  final String title;
  final String? answer;
}

class _HelpBottomNav extends StatelessWidget {
  const _HelpBottomNav({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    final navHeight = data.sy(64).clamp(58.0, 68.0);
    return Container(
      height: navHeight + data.bottomOffset,
      padding: EdgeInsets.fromLTRB(
        data.sx(12),
        0,
        data.sx(12),
        data.bottomOffset,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(data.sr(16))),
      ),
      child: SizedBox(
        height: navHeight,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _HelpNavItem(
              label: 'Home',
              svgAsset: 'assets/images/bottom_nav_home_icon.svg',
              onTap: () => Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.homeOwnerInterface),
            ),
            _HelpNavItem(
              label: 'Estimates',
              svgAsset: 'assets/images/bottom_nav_estimates_icon.svg',
              onTap: () => Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.homeOwnerEstimates),
            ),
            _HelpNavItem(
              label: 'Projects',
              svgAsset: 'assets/images/bottom_nav_projects_icon.svg',
              onTap: () => Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.homeOwnerProjects),
            ),
            _HelpNavItem(
              label: 'Notification',
              svgAsset: 'assets/images/bottom_nav_notification_icon.svg',
              onTap: () => Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.homeOwnerNotification),
            ),
            _HelpNavItem(
              label: 'Profile',
              svgAsset: 'assets/images/bottom_nav_profile_icon.svg',
              active: true,
              onTap: () => Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.homeOwnerProfile),
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpNavItem extends StatelessWidget {
  const _HelpNavItem({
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
                    color: active
                        ? AppColors.primaryGrStart
                        : const Color(0xFF9A9A9A),
                  )
                : label == 'Notification'
                ? Icon(
                    active
                        ? Icons.notifications
                        : Icons.notifications_none_outlined,
                    size: 20,
                    color: active
                        ? AppColors.primaryGrStart
                        : const Color(0xFF9A9A9A),
                  )
                : SvgPicture.asset(
                    svgAsset,
                    fit: BoxFit.contain,
                    colorFilter: ColorFilter.mode(
                      active
                          ? AppColors.primaryGrStart
                          : const Color(0xFF9A9A9A),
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
