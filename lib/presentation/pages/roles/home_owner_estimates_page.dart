import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerEstimatesPage extends StatefulWidget {
  const HomeOwnerEstimatesPage({super.key});

  @override
  State<HomeOwnerEstimatesPage> createState() => _HomeOwnerEstimatesPageState();
}

class _HomeOwnerEstimatesPageState extends State<HomeOwnerEstimatesPage> {
  bool _showDesigns = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static const _items = [
    _EstimateData(
      title: 'Residential Project',
      dateText: 'Jan 15, 2024',
      icon: Icons.home_work_outlined,
      isPrimaryTitle: true,
    ),
    _EstimateData(
      title: 'Villa Windows',
      dateText: 'Jan 15, 2024',
      icon: Icons.folder_rounded,
    ),
    _EstimateData(
      title: 'Office Renovation',
      dateText: 'Jan 20, 2024',
      icon: Icons.folder_rounded,
    ),
    _EstimateData(
      title: 'Park Landscaping',
      dateText: 'Jan 22, 2024',
      icon: Icons.folder_rounded,
    ),
    _EstimateData(
      title: 'Shopping Mall',
      dateText: 'Jan 25, 2024',
      icon: Icons.folder_rounded,
    ),
    _EstimateData(
      title: 'Commercial Building',
      dateText: 'Jan 15, 2024',
      icon: Icons.apartment_rounded,
      isPrimaryTitle: true,
    ),
  ];

  static const _designItems = [
    _DesignData(title: 'Residential Project'),
    _DesignData(title: 'Villa Windows'),
    _DesignData(title: 'Office Renovation'),
    _DesignData(title: 'Park Landscaping'),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        final normalizedQuery = _searchQuery.trim().toLowerCase();
        final filteredEstimates = _items
            .where((item) => item.title.toLowerCase().contains(normalizedQuery))
            .toList();
        final filteredDesigns = _designItems
            .where((item) => item.title.toLowerCase().contains(normalizedQuery))
            .toList();
        return Stack(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                0,
                data.sy(59),
                0,
                bottomNavHeight + data.sy(16),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
                    child: _buildTopBar(context, data),
                  ),
                  SizedBox(height: data.sy(16)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
                    child: Container(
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
                                gradient: _showDesigns ? null : AppColors.primaryGrGradient,
                                borderRadius: BorderRadius.circular(data.sr(12)),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(data.sr(12)),
                                onTap: () => setState(() => _showDesigns = false),
                                child: Center(
                                  child: Text(
                                    'My Estimates',
                                    style: TextStyle(
                                      color: _showDesigns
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
                                gradient: _showDesigns ? AppColors.primaryGrGradient : null,
                                borderRadius: BorderRadius.circular(data.sr(12)),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(data.sr(12)),
                                onTap: () => setState(() => _showDesigns = true),
                                child: Center(
                                  child: Text(
                                    'My Designs',
                                    style: TextStyle(
                                      color: _showDesigns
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
                  ),
                  SizedBox(height: data.sy(10)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
                    child: Container(
                      height: data.sy(49).clamp(46.0, 52.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(data.sr(41)),
                        border: Border.all(color: const Color(0xFFD7D7D7)),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            color: const Color(0xFF9CA3AF),
                            size: data.sr(20),
                          ),
                          SizedBox(width: data.sx(6)),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) => setState(() => _searchQuery = value),
                              decoration: InputDecoration(
                                hintText: 'Search Estimates...',
                                hintStyle: TextStyle(
                                  color: const Color(0xFF9CA3AF),
                                  fontSize: data.sp(14).clamp(12.0, 14.0),
                                  fontWeight: FontWeight.w400,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                              style: TextStyle(
                                color: const Color(0xFF3E3E3E),
                                fontSize: data.sp(14).clamp(12.0, 14.0),
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.tune_rounded,
                            color: const Color(0xFF8C95A3),
                            size: data.sr(18),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: data.sy(14)),
                  Expanded(
                    child: _showDesigns
                        ? (filteredDesigns.isEmpty
                              ? _EmptySearchState(data: data)
                              : _DesignsGrid(data: data, items: filteredDesigns))
                        : (filteredEstimates.isEmpty
                              ? _EmptySearchState(data: data)
                              : ListView.separated(
                                  physics: const BouncingScrollPhysics(),
                                  padding: EdgeInsets.fromLTRB(
                                    data.sx(16),
                                    data.sy(2),
                                    data.sx(16),
                                    data.sy(10),
                                  ),
                                  itemCount: filteredEstimates.length,
                                  separatorBuilder: (_, __) => SizedBox(height: data.sy(12)),
                                  itemBuilder: (context, index) => _EstimateCard(
                                    data: data,
                                    item: filteredEstimates[index],
                                  ),
                                )),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _EstimatesBottomNav(data: data),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return SizedBox(
      height: data.sy(30).clamp(28.0, 34.0),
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
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Text(
              _showDesigns ? 'My Designs' : 'My Estimates',
              textAlign: TextAlign.right,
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

class _DesignsGrid extends StatelessWidget {
  const _DesignsGrid({required this.data, required this.items});

  final ResponsivePageData data;
  final List<_DesignData> items;

  @override
  Widget build(BuildContext context) {
    final leftItems = <_DesignData>[];
    final rightItems = <_DesignData>[];
    for (int i = 0; i < items.length; i++) {
      if (i.isEven) {
        leftItems.add(items[i]);
      } else {
        rightItems.add(items[i]);
      }
    }
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(data.sx(16), data.sy(4), data.sx(16), data.sy(10)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: List.generate(leftItems.length, (index) {
                return Padding(
                  padding: EdgeInsets.only(bottom: index == leftItems.length - 1 ? 0 : data.sy(16)),
                  child: _DesignCard(
                    data: data,
                    height: index == 0
                        ? data.sy(252).clamp(220.0, 265.0)
                        : data.sy(220).clamp(196.0, 235.0),
                  ),
                );
              }),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Column(
              children: List.generate(rightItems.length, (index) {
                return Padding(
                  padding: EdgeInsets.only(bottom: index == rightItems.length - 1 ? 0 : data.sy(16)),
                  child: _DesignCard(
                    data: data,
                    height: index == 0
                        ? data.sy(317).clamp(270.0, 332.0)
                        : data.sy(252).clamp(220.0, 265.0),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySearchState extends StatelessWidget {
  const _EmptySearchState({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'No matching results',
        style: TextStyle(
          color: const Color(0xFF8C95A3),
          fontSize: data.sp(14).clamp(12.0, 14.0),
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _DesignCard extends StatelessWidget {
  const _DesignCard({required this.data, required this.height});

  final ResponsivePageData data;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(data.sr(12)),
        image: const DecorationImage(
          image: AssetImage('assets/images/home_owner_estimate_slide_a.png'),
          fit: BoxFit.cover,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: data.sy(6),
            right: data.sx(6),
            child: SizedBox(
              width: data.sr(24),
              height: data.sr(24),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.favorite,
                    color: Colors.white,
                    size: data.sr(22),
                  ),
                  Icon(
                    Icons.favorite,
                    color: const Color(0xFFD86A7A),
                    size: data.sr(16),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EstimateCard extends StatelessWidget {
  const _EstimateCard({required this.data, required this.item});

  final ResponsivePageData data;
  final _EstimateData item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(data.sr(13)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            width: data.sr(48),
            height: data.sr(48),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F5F3),
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Icon(
              item.icon,
              color: const Color(0xFF4C8F70),
              size: data.sr(22),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    color: item.isPrimaryTitle
                        ? Colors.black
                        : const Color(0xFF4A5565),
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: data.sy(2)),
                Text(
                  item.dateText,
                  style: TextStyle(
                    color: const Color(0xFF6A7282),
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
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
                Icon(Icons.remove_red_eye_outlined, color: Colors.white, size: data.sr(14)),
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
    );
  }
}

class _EstimatesBottomNav extends StatelessWidget {
  const _EstimatesBottomNav({required this.data});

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
          _EstimatesNavItem(
            label: 'Home',
            svgAsset: 'assets/images/bottom_nav_home_icon.svg',
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerInterface,
            ),
          ),
          const _EstimatesNavItem(
            label: 'Estimates',
            svgAsset: 'assets/images/bottom_nav_estimates_icon.svg',
            active: true,
          ),
          _EstimatesNavItem(
            label: 'Projects',
            svgAsset: 'assets/images/bottom_nav_projects_icon.svg',
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerProjects,
            ),
          ),
          _EstimatesNavItem(
            label: 'Notification',
            svgAsset: 'assets/images/bottom_nav_notification_icon.svg',
            onTap: () => Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerNotification,
            ),
          ),
          _EstimatesNavItem(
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

class _EstimatesNavItem extends StatelessWidget {
  const _EstimatesNavItem({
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

class _EstimateData {
  const _EstimateData({
    required this.title,
    required this.dateText,
    required this.icon,
    this.isPrimaryTitle = false,
  });

  final String title;
  final String dateText;
  final IconData icon;
  final bool isPrimaryTitle;
}

class _DesignData {
  const _DesignData({required this.title});

  final String title;
}
