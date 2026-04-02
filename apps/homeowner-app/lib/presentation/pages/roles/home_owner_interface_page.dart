import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerInterfacePage extends StatelessWidget {
  const HomeOwnerInterfacePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _homeEstimates = [
    _EstimateItemData(
      designId: 'residential-project',
      title: 'Residential Project',
      dateText: 'Jan 15, 2024',
    ),
    _EstimateItemData(
      designId: 'villa-windows',
      title: 'Villa Windows',
      dateText: 'Jan 15, 2024',
    ),
    _EstimateItemData(
      designId: 'office-renovation',
      title: 'Office Renovation',
      dateText: 'Jan 20, 2024',
    ),
    _EstimateItemData(
      designId: 'park-landscaping',
      title: 'Park Landscaping',
      dateText: 'Jan 22, 2024',
    ),
    _EstimateItemData(
      designId: 'shopping-mall',
      title: 'Shopping Mall',
      dateText: 'Jan 25, 2024',
    ),
    _EstimateItemData(
      designId: 'commercial-building',
      title: 'Commercial Building',
      dateText: 'Jan 15, 2024',
    ),
  ];

  Future<void> _navigateFromQuickTab(BuildContext context, int index) async {
    if (index == 0) {
      await Navigator.of(
        context,
      ).pushNamed(AppRouter.homeOwnerLetsCalculateDoorsGate);
    } else if (index == 1) {
      await Navigator.of(context).pushNamed(AppRouter.homeOwnerWindowEstimate);
    } else if (index == 2) {
      await Navigator.of(context).pushNamed(AppRouter.homeOwnerSafetyGrills);
    } else if (index == 3) {
      await Navigator.of(context).pushNamed(AppRouter.homeOwnerWardrobePanels);
    } else if (index == 4) {
      await Navigator.of(context).pushNamed(AppRouter.homeOwnerSpaceDesigner);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF2F4F3),
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        final isTablet = data.width >= 700;
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        final contentHorizontalPadding = isTablet
            ? (data.width * 0.06).clamp(24.0, 64.0).toDouble()
            : data.sx(32).clamp(20.0, 32.0).toDouble();
        final estimatorWidth = isTablet
            ? (data.width - (contentHorizontalPadding * 2))
                  .clamp(540.0, 980.0)
                  .toDouble()
            : data.sx(311).clamp(280.0, 311.0);
        final expandedHeight = data.sy(286).clamp(252.0, 298.0);
        final collapsedHeight = data.sy(180).clamp(160.0, 200.0);

        return Stack(
          children: [
            CustomScrollView(
              physics: const ClampingScrollPhysics(),
              slivers: [
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _HeaderDelegate(
                    maxHeight: expandedHeight,
                    minHeight: collapsedHeight,
                    radius: data.sr(24),
                    data: data,
                  ),
                ),
                SliverToBoxAdapter(
                  child: Container(
                    decoration: const BoxDecoration(color: Colors.white),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        contentHorizontalPadding,
                        data.sy(8),
                        contentHorizontalPadding,
                        bottomNavHeight + data.sy(16) + data.sy(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _QuickTabs(
                            data: data,
                            onChanged: (index) async {
                              if (index != null) {
                                await _navigateFromQuickTab(
                                  context,
                                  index,
                                );
                              }
                            },
                          ),
                          SizedBox(height: data.sy(26)),
                          Align(
                            alignment: Alignment.center,
                            child: SizedBox(
                              width: estimatorWidth,
                              child: _EstimatorCard(
                                data: data,
                                isTablet: isTablet,
                              ),
                            ),
                          ),
                          SizedBox(height: data.sy(14)),
                          Row(
                            children: [
                              Text(
                                'My Estimates',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: data.sp(18).clamp(14.0, 18.0),
                                  color: const Color(0xFF101010),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '6 Folders',
                                style: TextStyle(
                                  fontWeight: FontWeight.w400,
                                  fontSize: data.sp(11).clamp(9.0, 11.0),
                                  color: const Color(0xFF6B6B6B),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: data.sy(8)),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _homeEstimates.length,
                            separatorBuilder: (context, index) =>
                                SizedBox(
                                  height: data.sy(10).clamp(8.0, 14.0),
                                ),
                            itemBuilder: (context, index) {
                              final item = _homeEstimates[index];
                              return _EstimateListTile(
                                data: data,
                                designId: item.designId,
                                title: item.title,
                                dateText: item.dateText,
                              );
                            },
                          ),
                        ],
                      ),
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
              ),
            ),
            Positioned(
              right: data.sx(22),
              bottom: bottomNavHeight + data.sy(10),
              child: InkWell(
                onTap: () => _showVettingPopup(context, data),
                borderRadius: BorderRadius.circular(data.sr(30)),
                child: Container(
                  width: data.sx(56).clamp(48.0, 56.0),
                  height: data.sy(56).clamp(48.0, 56.0),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGrGradient,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(data.sr(14)),
                      topRight: Radius.circular(data.sr(36)),
                      bottomLeft: Radius.circular(data.sr(36)),
                      bottomRight: Radius.circular(data.sr(42)),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x22000000),
                        blurRadius: 14,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: SizedBox(
                      width: data.sr(20).clamp(16.0, 20.0),
                      height: data.sr(20).clamp(16.0, 20.0),
                      child: SvgPicture.asset(
                        'assets/images/home_owner_floating_icon.svg',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

void _showVettingPopup(BuildContext context, ResponsivePageData data) {
  final siteAddressController = TextEditingController();
  final noteController = TextEditingController();
  final allowDropdownInteraction = ValueNotifier<bool>(false);
  String selectedType = 'Main Gate';

  Future<void>.delayed(const Duration(milliseconds: 250), () {
    if (!context.mounted) return;
    allowDropdownInteraction.value = true;
  });

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Vetting',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, animation, secondaryAnimation) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return Material(
            type: MaterialType.transparency,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context).pop(),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                      child: Container(color: const Color(0x8C404040)),
                    ),
                  ),
                ),
                Center(
                  child: GestureDetector(
                    onTap: () {},
                    child: Container(
                      width: data.sx(320).clamp(300.0, 340.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(data.sr(25)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1A000000),
                            blurRadius: 15,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.fromLTRB(
                              data.sx(24),
                              data.sy(16),
                              data.sx(24),
                              data.sy(12),
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: const Color(0xFFE5E5E5),
                                  width: data.sx(1.3).clamp(1.0, 1.4),
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Vetting Information',
                                  style: TextStyle(
                                    color: const Color(0xFF4A5565),
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(24).clamp(18.0, 24.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(2)),
                                Text(
                                  'Share your experience with this product',
                                  style: TextStyle(
                                    color: const Color(0xFF6A7282),
                                    fontWeight: FontWeight.w400,
                                    fontSize: data.sp(10).clamp(9.0, 10.0),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              data.sx(24),
                              data.sy(16),
                              data.sx(24),
                              data.sy(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Site Address',
                                  style: TextStyle(
                                    color: const Color(0xFF7A8391),
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(10.5).clamp(10.0, 11.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(8)),
                                TextField(
                                  controller: siteAddressController,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.only(
                                      bottom: data.sy(10),
                                    ),
                                    hintText: 'What’s your site address?',
                                    hintStyle: TextStyle(
                                      color: const Color(0xFF9CA3AF),
                                      fontSize: data.sp(12.2).clamp(11.0, 13.0),
                                      fontWeight: FontWeight.w400,
                                    ),
                                    enabledBorder: const UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: Colors.transparent,
                                      ),
                                    ),
                                    focusedBorder: const UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: Colors.transparent,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: data.sy(18)),
                                Text(
                                  'Category',
                                  style: TextStyle(
                                    color: const Color(0xFF7A8391),
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(10.5).clamp(10.0, 11.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(2)),
                                ValueListenableBuilder<bool>(
                                  valueListenable: allowDropdownInteraction,
                                  builder: (context, canInteract, _) {
                                    return IgnorePointer(
                                      ignoring: !canInteract,
                                      child: DropdownButtonFormField<String>(
                                        initialValue: selectedType,
                                        autofocus: false,
                                        items:
                                            [
                                                  'Main Gate',
                                                  'Windows',
                                                  'Safety Grills',
                                                  'Wardrobe & Panels',
                                                ]
                                                .map(
                                                  (label) =>
                                                      DropdownMenuItem<String>(
                                                        value: label,
                                                        child: Text(
                                                          label,
                                                          style: TextStyle(
                                                            color: const Color(
                                                              0xFF646464,
                                                            ),
                                                            fontSize: data
                                                                .sp(14)
                                                                .clamp(
                                                                  13.0,
                                                                  14.0,
                                                                ),
                                                            fontWeight:
                                                                FontWeight.w400,
                                                          ),
                                                        ),
                                                      ),
                                                )
                                                .toList(),
                                        onChanged: (value) {
                                          if (value == null) return;
                                          setModalState(
                                            () => selectedType = value,
                                          );
                                        },
                                        borderRadius: BorderRadius.circular(
                                          data.sr(14),
                                        ),
                                        dropdownColor: Colors.white,
                                        menuMaxHeight: data
                                            .sy(240)
                                            .clamp(180.0, 260.0),
                                        style: TextStyle(
                                          color: const Color(0xFF646464),
                                          fontSize: data
                                              .sp(14)
                                              .clamp(13.0, 14.0),
                                          fontWeight: FontWeight.w400,
                                        ),
                                        decoration: InputDecoration(
                                          isDense: true,
                                          filled: true,
                                          fillColor: Colors.white,
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: data.sx(14),
                                            vertical: data.sy(11),
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              data.sr(12),
                                            ),
                                            borderSide: const BorderSide(
                                              color: Colors.transparent,
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              data.sr(12),
                                            ),
                                            borderSide: const BorderSide(
                                              color: Colors.transparent,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              data.sr(12),
                                            ),
                                            borderSide: const BorderSide(
                                              color: Colors.transparent,
                                            ),
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: Colors.black,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                SizedBox(height: data.sy(18)),
                                Text(
                                  'Note:',
                                  style: TextStyle(
                                    color: const Color(0xFF1F1F39),
                                    fontWeight: FontWeight.w400,
                                    fontSize: data.sp(12).clamp(11.0, 12.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(8)),
                                Container(
                                  height: data.sy(98).clamp(92.0, 106.0),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: Colors.transparent,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      data.sr(16),
                                    ),
                                  ),
                                  child: TextField(
                                    controller: noteController,
                                    maxLines: null,
                                    expands: true,
                                    style: TextStyle(
                                      color: const Color(0xFF1F1F39),
                                      fontSize: data.sp(12).clamp(11.0, 12.0),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    decoration: InputDecoration(
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.all(
                                        data.sx(20),
                                      ),
                                      hintText:
                                          'Anything you want to say to our team',
                                      hintStyle: TextStyle(
                                        color: const Color(0xFF9CA3AF),
                                        fontSize: data.sp(12).clamp(11.0, 12.0),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: data.sy(20)),
                                SizedBox(
                                  width: double.infinity,
                                  height: data.sy(48).clamp(45.0, 50.0),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: AppColors.primaryGrGradient,
                                      borderRadius: BorderRadius.circular(
                                        data.sr(12),
                                      ),
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(
                                          data.sr(12),
                                        ),
                                        onTap: () =>
                                            Navigator.of(context).pop(),
                                        child: Center(
                                          child: Text(
                                            'Submit',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              fontSize: data
                                                  .sp(14)
                                                  .clamp(13.0, 14.0),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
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
        },
      );
    },
  ).whenComplete(allowDropdownInteraction.dispose);
}

class _HeaderDelegate extends SliverPersistentHeaderDelegate {
  _HeaderDelegate({
    required this.maxHeight,
    required this.minHeight,
    required this.radius,
    required this.data,
  });

  final double maxHeight;
  final double minHeight;
  final double radius;
  final ResponsivePageData data;

  @override
  double get maxExtent => maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  bool shouldRebuild(covariant _HeaderDelegate oldDelegate) {
    return maxHeight != oldDelegate.maxHeight ||
        minHeight != oldDelegate.minHeight ||
        radius != oldDelegate.radius ||
        data != oldDelegate.data;
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    // Prevent shrinkOffset from overflowing when user scrolls past the pinned header min height
    final currentHeight = max(minExtent, maxExtent - shrinkOffset);
    final arrowOpacity = (1.0 - (shrinkOffset / 30)).clamp(0.0, 1.0);

    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none, // Allow painting outside bounds for fade gradient
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: 0,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: maxHeight,
              child: _HeroSection(data: data, shrinkOffset: shrinkOffset),
            ),
          ),
        ),
        if (arrowOpacity > 0)
          Positioned(
            bottom: radius + 4,
            left: 0,
            right: 0,
            child: Opacity(
              opacity: arrowOpacity,
              child: const Center(child: _AnimatedUpArrow(color: Colors.white)),
            ),
          ),
        // The fading gradient hanging below the header
        Positioned(
          left: 0,
          right: 0,
          top: currentHeight, // Exactly below the current header height
          height: data.sy(40).clamp(20.0, 40.0), // The height of the fade
          child: IgnorePointer(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Color(0x00FFFFFF)],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: radius,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 10,
                  offset: Offset(0, -4),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AnimatedUpArrow extends StatefulWidget {
  const _AnimatedUpArrow({this.color = Colors.black});
  final Color color;

  @override
  State<_AnimatedUpArrow> createState() => _AnimatedUpArrowState();
}

class _AnimatedUpArrowState extends State<_AnimatedUpArrow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _animation = Tween<double>(
      begin: 0,
      end: -8,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _animation.value),
          child: child,
        );
      },
      child: Icon(
        Icons.keyboard_arrow_up_rounded,
        color: widget.color,
        size: 28,
      ),
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({required this.data, required this.shrinkOffset});

  final ResponsivePageData data;
  final double shrinkOffset;

  @override
  Widget build(BuildContext context) {
    final heroHeight = data.sy(286).clamp(252.0, 298.0);

    return Container(
      height: heroHeight,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      child: Stack(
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
          Positioned(
            left: data.sx(21).clamp(14.0, 24.0),
            top: data.sy(30).clamp(20.0, 38.0),
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseAuth.instance.currentUser != null
                  ? FirebaseFirestore.instance
                        .collection('users')
                        .doc(FirebaseAuth.instance.currentUser!.uid)
                        .snapshots()
                  : null,
              builder: (context, snapshot) {
                String name = 'User';
                if (snapshot.hasData && snapshot.data!.exists) {
                  final userData =
                      snapshot.data!.data() as Map<String, dynamic>?;
                  if (userData != null) {
                    name =
                        userData['fullName'] ??
                        userData['name'] ??
                        userData['firstName'] ??
                        'User';
                  }
                } else if (FirebaseAuth.instance.currentUser?.displayName !=
                        null &&
                    FirebaseAuth
                        .instance
                        .currentUser!
                        .displayName!
                        .isNotEmpty) {
                  name = FirebaseAuth.instance.currentUser!.displayName!;
                }

                String initials = '';
                final parts = name.trim().split(RegExp(r'\s+'));
                if (parts.isNotEmpty) {
                  initials += parts.first.isNotEmpty
                      ? parts.first[0].toUpperCase()
                      : '';
                  if (parts.length > 1) {
                    initials += parts.last.isNotEmpty
                        ? parts.last[0].toUpperCase()
                        : '';
                  }
                }
                if (initials.isEmpty) initials = 'U';

                return InkWell(
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed(AppRouter.homeOwnerProfile),
                  borderRadius: BorderRadius.circular(data.sr(20)),
                  child: Container(
                    width: data.sr(40).clamp(36.0, 44.0),
                    height: data.sr(40).clamp(36.0, 44.0),
                    decoration: const BoxDecoration(
                      color: Color(0xFF4B8F6F),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x1A000000),
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initials,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                        fontSize: data.sp(16).clamp(14.0, 18.0),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            right: data.sx(12),
            top: data.sy(30).clamp(20.0, 38.0),
            height: data.sy(49).clamp(42.0, 49.0),
            child: _AnimatedHeaderIcons(data: data, shrinkOffset: shrinkOffset),
          ),
          Positioned(
            right: data.sx(16),
            top: data.sy(85).clamp(70.0, 95.0),
            width: data.sx(140).clamp(120.0, 160.0),
            height: data.sy(140).clamp(120.0, 160.0),
            child: _AnimatedCategorySlider(data: data, shrinkOffset: shrinkOffset),
          ),
          Positioned(
            left: data.sx(21).clamp(14.0, 24.0),
            right: data.sx(32).clamp(20.0, 36.0),
            top: data.sy(85).clamp(70.0, 95.0),
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseAuth.instance.currentUser != null
                  ? FirebaseFirestore.instance
                        .collection('users')
                        .doc(FirebaseAuth.instance.currentUser!.uid)
                        .snapshots()
                  : null,
              builder: (context, snapshot) {
                String name = 'User';
                if (snapshot.hasData && snapshot.data!.exists) {
                  final data = snapshot.data!.data() as Map<String, dynamic>?;
                  if (data != null) {
                    name =
                        data['fullName'] ??
                        data['name'] ??
                        data['firstName'] ??
                        'User';
                  }
                } else if (FirebaseAuth.instance.currentUser?.displayName !=
                        null &&
                    FirebaseAuth
                        .instance
                        .currentUser!
                        .displayName!
                        .isNotEmpty) {
                  name = FirebaseAuth.instance.currentUser!.displayName!;
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: _DelayedTypingGreeting(
                        name: name,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: data.sp(33).clamp(22.0, 33.0),
                          shadows: const [
                            Shadow(
                              color: Color(0x29000000),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: data.sy(50).clamp(40.0, 65.0)),
                    _AnimatedTrendingText(
                      data: data,
                      shrinkOffset: shrinkOffset,
                      text: 'Trending designs of 2026',
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickTabs extends StatefulWidget {
  const _QuickTabs({required this.data, required this.onChanged});

  final ResponsivePageData data;
  final Future<void> Function(int?) onChanged;

  @override
  State<_QuickTabs> createState() => _QuickTabsState();
}

class _QuickTabsState extends State<_QuickTabs> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final isTablet = data.width >= 700;
    final tabGap = data.sx(8).clamp(6.0, 10.0);
    final tabsData = HomeOwnerCategoryMap.mainCategories;
    final tabs = List.generate(tabsData.length, (index) {
      final item = tabsData[index];
      return _TabChip(
        data: data,
        label: item.label,
        svgAsset: item.svgAsset ?? '',
        pngAsset: item.pngAsset,
        selected: _selectedIndex == index,
        onTap: () async {
          setState(() => _selectedIndex = index);
          await widget.onChanged(_selectedIndex);
          if (!mounted) return;
          setState(() => _selectedIndex = null);
        },
      );
    });

    if (isTablet) {
      return Center(
        child: Wrap(
          spacing: tabGap,
          runSpacing: tabGap,
          alignment: WrapAlignment.center,
          children: tabs,
        ),
      );
    }

    return Center(
      child: Wrap(
        spacing: tabGap,
        runSpacing: data.sy(12).clamp(10.0, 14.0),
        alignment: WrapAlignment.spaceBetween,
        children: tabs,
      ),
    );
  }
}

class _DelayedTypingGreeting extends StatefulWidget {
  const _DelayedTypingGreeting({required this.name, required this.style});

  final String name;
  final TextStyle style;

  @override
  State<_DelayedTypingGreeting> createState() => _DelayedTypingGreetingState();
}

class _DelayedTypingGreetingState extends State<_DelayedTypingGreeting>
    with TickerProviderStateMixin {
  Timer? _replayTimer;
  Timer? _typingTimer;
  int _visibleChars = 0;

  late final AnimationController _waveController;
  late final Animation<double> _waveAnimation;

  @override
  void initState() {
    super.initState();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _waveAnimation = Tween<double>(begin: 0.0, end: 0.35).animate(
      CurvedAnimation(parent: _waveController, curve: Curves.easeInOut),
    );

    _restartTypingCycle();
    _replayTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      _restartTypingCycle();
    });
  }

  void _restartTypingCycle() {
    _typingTimer?.cancel();
    _waveController.stop();
    setState(() {
      _visibleChars = 0;
    });
    _startTyping();
  }

  void _startTyping() {
    final text = 'Hi ${widget.name}!';
    _typingTimer = Timer.periodic(const Duration(milliseconds: 85), (timer) {
      if (!mounted) return;
      if (_visibleChars >= text.length) {
        timer.cancel();
        _waveController.forward().then((_) {
          if (mounted) _waveController.reverse();
        });
        return;
      }
      setState(() {
        _visibleChars += 1;
      });
    });
  }

  @override
  void didUpdateWidget(covariant _DelayedTypingGreeting oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.name != widget.name) {
      _restartTypingCycle();
    }
  }

  @override
  void dispose() {
    _replayTimer?.cancel();
    _typingTimer?.cancel();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = 'Hi ${widget.name}!';
    final visibleText = text.substring(0, min(_visibleChars, text.length));

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(visibleText, maxLines: 1, style: widget.style),
        if (_visibleChars >= text.length)
          AnimatedBuilder(
            animation: _waveAnimation,
            builder: (context, child) {
              return Transform.rotate(
                angle: _waveAnimation.value,
                alignment: Alignment.bottomRight,
                child: child,
              );
            },
            child: Padding(
              padding: const EdgeInsets.only(left: 6.0),
              child: Text('👋🏻', style: widget.style),
            ),
          ),
      ],
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.data,
    required this.label,
    required this.svgAsset,
    this.pngAsset,
    required this.onTap,
    this.selected = false,
  });

  final ResponsivePageData data;
  final String label;
  final String svgAsset;
  final String? pngAsset;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final size = data.sx(98).clamp(92.0, 106.0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(16)),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: selected ? null : const Color(0xFFF0F5F3),
          gradient: selected ? AppColors.primaryGrGradient : null,
          borderRadius: BorderRadius.circular(data.sr(16)),
          border: selected ? null : Border.all(color: const Color(0xFFE0E3E1)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: data.sr(34).clamp(28.0, 34.0),
              height: data.sr(34).clamp(28.0, 34.0),
              child: pngAsset != null
                  ? Image.asset(
                      pngAsset!,
                      fit: BoxFit.contain,
                      color: selected ? Colors.white : const Color(0xFF4B8F6F),
                      colorBlendMode: BlendMode.srcIn,
                      errorBuilder: (context, error, stackTrace) {
                        return SvgPicture.asset(
                          svgAsset,
                          fit: BoxFit.contain,
                          colorFilter: ColorFilter.mode(
                            selected ? Colors.white : const Color(0xFF4B8F6F),
                            BlendMode.srcIn,
                          ),
                        );
                      },
                    )
                  : SvgPicture.asset(
                      svgAsset,
                      fit: BoxFit.contain,
                      colorFilter: ColorFilter.mode(
                        selected ? Colors.white : const Color(0xFF4B8F6F),
                        BlendMode.srcIn,
                      ),
                    ),
            ),
            SizedBox(height: data.sy(8)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: data.sx(4)),
              child: Text(
                label,
                maxLines: 2,
                softWrap: true,
                overflow: TextOverflow.visible,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFF202020),
                  fontSize: data.sp(10).clamp(9.0, 11.0),
                  fontWeight: FontWeight.w500,
                  height: 1.1,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EstimatorCard extends StatefulWidget {
  const _EstimatorCard({required this.data, required this.isTablet});

  final ResponsivePageData data;
  final bool isTablet;

  @override
  State<_EstimatorCard> createState() => _EstimatorCardState();
}

class _EstimatorCardState extends State<_EstimatorCard> {
  static const _virtualItemCount = 1000000;
  static const _fallbackSlides = [
    'assets/images/home_owner_estimate_slide_a.png',
    'assets/images/home_owner_estimate_slide_b.png',
    'assets/images/home_owner_estimate_slide_c.png',
    'assets/images/window_type_gallery_1.png',
    'assets/images/window_type_gallery_2.png',
    'assets/images/window_type_gallery_3.png',
    'assets/images/window_type_gallery_4.png',
    'assets/images/window_type_gallery_5.png',
    'assets/images/window_type_gallery_6.png',
    'assets/images/window_type_gallery_7.png',
    'assets/images/window_type_gallery_8.png',
    'assets/images/window_type_gallery_9.png',
    'assets/images/front_elevation_italian.png',
    'assets/images/front_elevation_spanish.png',
    'assets/images/front_elevation_victorian.png',
    'assets/images/front_elevation_straight.png',
    'assets/images/frame_12_aluminum_preview.png',
    'assets/images/frame_upvc_preview.png',
  ];

  final Random _random = Random();
  late PageController _pageController;
  Timer? _timer;
  int _currentIndex = 0;
  List<String> _slides = const [];
  bool _loadedFromGallery = false;

  @override
  void initState() {
    super.initState();
    _slides = List<String>.from(_fallbackSlides)..shuffle(_random);
    final midpoint = _virtualItemCount ~/ 2;
    _currentIndex = midpoint - (midpoint % _slides.length);
    _pageController = PageController(
      initialPage: _currentIndex,
      viewportFraction: widget.isTablet ? 0.46 : 0.80,
    );
    _configureAutoSlide();
    _loadRandomGallerySlides();
  }

  Future<void> _loadRandomGallerySlides() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('inspiration_gallery')
          .where('status', isEqualTo: 'active')
          .orderBy('updatedAt', descending: true)
          .limit(200)
          .get();

      final urls = snapshot.docs
          .map((doc) => doc.data())
          .where((data) {
            final targetApps = data['targetApps'];
            if (targetApps is! List) return true;
            final normalized = targetApps
                .map((e) => e.toString().trim().toLowerCase())
                .where((e) => e.isNotEmpty)
                .toSet();
            return normalized.isEmpty || normalized.contains('homeowner');
          })
          .map((data) => (data['imageUrl'] ?? '').toString().trim())
          .where((url) => url.isNotEmpty)
          .toSet()
          .toList();

      if (!mounted || urls.isEmpty) return;

      urls.shuffle(_random);
      final midpoint = _virtualItemCount ~/ 2;
      final newInitial = midpoint - (midpoint % urls.length);

      setState(() {
        _slides = urls;
        _loadedFromGallery = true;
        _currentIndex = newInitial;
      });

      _pageController.jumpToPage(newInitial);
      _configureAutoSlide();
    } catch (_) {
      // Keep local fallback slides if gallery fetch fails.
    }
  }

  @override
  void didUpdateWidget(covariant _EstimatorCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isTablet != widget.isTablet) {
      _pageController.dispose();
      _pageController = PageController(
        initialPage: _currentIndex,
        viewportFraction: widget.isTablet ? 0.46 : 0.80,
      );
    }
  }

  void _configureAutoSlide() {
    _timer?.cancel();
    if (_slides.isEmpty) return;

    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_pageController.hasClients) {
        final nextPage = _currentIndex + 1;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutQuart,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return Container(
      height: widget.isTablet
          ? data.sy(316).clamp(280.0, 360.0)
          : data.sy(214).clamp(192.0, 236.0),
      color: Colors.transparent,
      child: Column(
        children: [
          SizedBox(
            height: widget.isTablet
                ? data.sy(252).clamp(220.0, 288.0)
                : data.sy(154).clamp(140.0, 170.0),
            child: Stack(
              alignment: Alignment.center,
              children: [
                PageView.builder(
                  controller: _pageController,
                  physics: const BouncingScrollPhysics(),
                  onPageChanged: (index) {
                    setState(() => _currentIndex = index);
                    _configureAutoSlide();
                  },
                  itemCount: _virtualItemCount,
                  itemBuilder: (context, index) {
                    return AnimatedBuilder(
                      animation: _pageController,
                      builder: (context, child) {
                        double distance = (_currentIndex - index)
                            .abs()
                            .toDouble();
                        if (_pageController.hasClients &&
                            _pageController.position.hasContentDimensions) {
                          final page =
                              _pageController.page ?? _currentIndex.toDouble();
                          distance = (page - index).abs();
                        }
                        final isFocused = distance < 0.45;
                        final scale = (1 - (distance * 0.12)).clamp(0.86, 1.0);
                        final opacity = isFocused ? 1.0 : 0.42;
                        return Transform.scale(
                          scale: scale,
                          child: Opacity(opacity: opacity, child: child),
                        );
                      },
                      child: _buildCarouselCard(
                        data,
                        _slides[index % _slides.length],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          SizedBox(height: data.sy(12)),
          _buildCalculateButton(context, data),
        ],
      ),
    );
  }

  Widget _buildCarouselCard(ResponsivePageData data, String imageAsset) {
    return _CarouselCardItem(
      data: data,
      imageAsset: imageAsset,
      isNetwork: _loadedFromGallery,
      fallbackSlides: _fallbackSlides,
    );
  }

  Widget _buildCalculateButton(BuildContext context, ResponsivePageData data) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pushNamed(AppRouter.homeOwnerInspirationGallery);
      },
      borderRadius: BorderRadius.circular(data.sr(10)),
      child: Container(
        height: data.sy(40).clamp(36.0, 44.0),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGrGradient,
          borderRadius: BorderRadius.circular(data.sr(10)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryGrStart.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.photo_library_outlined,
              color: Colors.white,
              size: data.sr(18).clamp(16.0, 20.0),
            ),
            SizedBox(width: data.sx(10)),
            Text(
              'Inspiration Gallery',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: data.sp(16).clamp(14.0, 16.0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CarouselCardItem extends StatefulWidget {
  const _CarouselCardItem({
    required this.data,
    required this.imageAsset,
    required this.isNetwork,
    required this.fallbackSlides,
  });

  final ResponsivePageData data;
  final String imageAsset;
  final bool isNetwork;
  final List<String> fallbackSlides;

  @override
  State<_CarouselCardItem> createState() => _CarouselCardItemState();
}

class _CarouselCardItemState extends State<_CarouselCardItem>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final data = widget.data;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: data.sx(6)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(data.sr(20)),
        border: Border.all(color: const Color(0x220F172A), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(data.sr(20)),
        child: widget.isNetwork
            ? Image.network(
                widget.imageAsset,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    color: const Color(0xFFF2F4F3),
                    child: const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Color(0xFF4B8F6F),
                        ),
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  final fallback =
                      widget.fallbackSlides[Random().nextInt(
                        widget.fallbackSlides.length,
                      )];
                  return Image.asset(fallback, fit: BoxFit.cover);
                },
              )
            : Image.asset(widget.imageAsset, fit: BoxFit.cover),
      ),
    );
  }
}

class _EstimateListTile extends StatelessWidget {
  const _EstimateListTile({
    required this.data,
    required this.designId,
    required this.title,
    required this.dateText,
  });

  final ResponsivePageData data;
  final String designId;
  final String title;
  final String dateText;

  @override
  Widget build(BuildContext context) {
    final isBuildingType =
        title.toLowerCase().contains('residential') ||
        title.toLowerCase().contains('commercial');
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
              isBuildingType ? Icons.apartment_outlined : Icons.folder_rounded,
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
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xFF4A5565),
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: data.sy(2)),
                Text(
                  dateText,
                  style: TextStyle(
                    color: const Color(0xFF6A7282),
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () => Navigator.of(context).pushNamed(
              AppRouter.homeOwnerEstimatePreview,
              arguments: {
                'designId': designId,
                'title': title,
                'dateText': dateText,
              },
            ),
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: Container(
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
          ),
        ],
      ),
    );
  }
}

class _EstimateItemData {
  const _EstimateItemData({
    required this.designId,
    required this.title,
    required this.dateText,
  });

  final String designId;
  final String title;
  final String dateText;
}

class _AnimatedHeaderIcons extends StatefulWidget {
  const _AnimatedHeaderIcons({required this.data, required this.shrinkOffset});
  final ResponsivePageData data;
  final double shrinkOffset;

  @override
  State<_AnimatedHeaderIcons> createState() => _AnimatedHeaderIconsState();
}

class _AnimatedHeaderIconsState extends State<_AnimatedHeaderIcons> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxTranslation = widget.data.sx(44).clamp(40.0, 50.0);
    
    return SizedBox(
      width: maxTranslation + widget.data.sr(32).clamp(30.0, 36.0),
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          final scrollProgress = (widget.shrinkOffset / 100.0).clamp(0.0, 1.0);
          final currentTranslation = maxTranslation * _animation.value * (1.0 - scrollProgress);
          
          return Stack(
            alignment: Alignment.centerRight,
            children: [
              // Chat Icon
              Transform.translate(
                offset: Offset(-currentTranslation, 0),
                child: Opacity(
                  opacity: (currentTranslation / maxTranslation).clamp(0.0, 1.0),
                  child: InkWell(
                    onTap: () {
                      // TODO: Navigate to chat page
                    },
                    borderRadius: BorderRadius.circular(widget.data.sr(24)),
                    child: Container(
                      padding: EdgeInsets.all(widget.data.sr(6)),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x1A000000),
                            blurRadius: 8,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.chat_bubble_rounded,
                        color: const Color(0xFF2E2D2D),
                        size: widget.data.sr(20).clamp(18.0, 22.0),
                      ),
                    ),
                  ),
                ),
              ),
              // Notification Icon
              child!,
            ],
          );
        },
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('notifications')
              .where('targetUserId', isEqualTo: 'default_homeowner')
              .where('isRead', isEqualTo: false)
              .snapshots(),
          builder: (context, snapshot) {
            final unreadCount = snapshot.data?.docs.length ?? 0;
            final hasUnread = unreadCount > 0;

            return InkWell(
              onTap: () => Navigator.of(context).pushNamed(AppRouter.homeOwnerNotification),
              borderRadius: BorderRadius.circular(widget.data.sr(24)),
              child: Container(
                padding: EdgeInsets.all(widget.data.sr(6)),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x1A000000),
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      Icons.notifications,
                      color: hasUnread ? const Color(0xFF4B8F6F) : const Color(0xFF2E2D2D),
                      size: widget.data.sr(20).clamp(18.0, 22.0),
                    ),
                    if (hasUnread)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          width: widget.data.sr(7).clamp(5.0, 9.0),
                          height: widget.data.sr(7).clamp(5.0, 9.0),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AnimatedTrendingText extends StatefulWidget {
  const _AnimatedTrendingText({
    required this.data,
    required this.shrinkOffset,
    required this.text,
  });

  final ResponsivePageData data;
  final double shrinkOffset;
  final String text;

  @override
  State<_AnimatedTrendingText> createState() => _AnimatedTrendingTextState();
}

class _AnimatedTrendingTextState extends State<_AnimatedTrendingText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    
    // Slight delay before animating in from left
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        // As shrinkOffset increases (user scrolls up), this progress goes 0 -> 1
        final scrollProgress = (widget.shrinkOffset / 60.0).clamp(0.0, 1.0);
        
        // Horizontal offset based on load animation (starts far left, moves to 0)
        final loadTranslationX = widget.data.sx(60) * (1.0 - _animation.value);
        
        // Fading out as user scrolls up
        final loadOpacity = _animation.value;
        final scrollOpacity = 1.0 - scrollProgress;
        
        final currentOpacity = (loadOpacity * scrollOpacity).clamp(0.0, 1.0);
        
        return Transform.translate(
          offset: Offset(-loadTranslationX, 0),
          child: Opacity(
            opacity: currentOpacity,
            child: child,
          ),
        );
      },
      child: Text(
        widget.text,
        style: TextStyle(
          fontFamily: 'joining writing',
          color: Colors.white,
          fontSize: widget.data.sp(22).clamp(18.0, 24.0),
          shadows: const [
            Shadow(
              color: Color(0x29000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedCategorySlider extends StatefulWidget {
  const _AnimatedCategorySlider({
    required this.data,
    required this.shrinkOffset,
  });

  final ResponsivePageData data;
  final double shrinkOffset;

  @override
  State<_AnimatedCategorySlider> createState() =>
      _AnimatedCategorySliderState();
}

class _AnimatedCategorySliderState extends State<_AnimatedCategorySlider>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _loadAnimation;
  Timer? _timer;
  int _currentIndex = 0;

  final List<String> _icons = [
    'assets/images/home_owner_windows_icon.svg',
    'assets/images/home_owner_main_gate_icon.svg',
    'assets/images/home_owner_clothing_wardrobe_icon.svg',
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _loadAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    // Initial load animation
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _controller.forward();
    });

    // Start cycling through icons
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (mounted) {
        setState(() {
          _currentIndex = (_currentIndex + 1) % _icons.length;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _loadAnimation,
      builder: (context, child) {
        // As shrinkOffset increases (user scrolls up), progress goes 0 -> 1
        final scrollProgress = (widget.shrinkOffset / 80.0).clamp(0.0, 1.0);

        // Slide in from right during initial load
        final loadOffsetX = widget.data.sx(150) * (1.0 - _loadAnimation.value);

        // Slide diagonally top-right when scrolling up
        final scrollOffsetX = widget.data.sx(60) * scrollProgress;
        final scrollOffsetY = -widget.data.sy(60) * scrollProgress;

        final currentTranslationX = loadOffsetX + scrollOffsetX;
        final currentTranslationY = scrollOffsetY;

        // Fade in on load, fade out on scroll
        final loadOpacity = _loadAnimation.value;
        final scrollOpacity = 1.0 - scrollProgress;
        
        // 0.4 max opacity for watermark effect
        final currentOpacity = (loadOpacity * scrollOpacity * 0.4).clamp(0.0, 0.4);

        return Transform.translate(
          offset: Offset(currentTranslationX, currentTranslationY),
          child: Opacity(
            opacity: currentOpacity,
            child: child,
          ),
        );
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 1000),
        switchInCurve: Curves.easeInOutCubic,
        switchOutCurve: Curves.easeInOutCubic,
        transitionBuilder: (Widget child, Animation<double> animation) {
          return FadeTransition(opacity: animation, child: child);
        },
        child: SvgPicture.asset(
          _icons[_currentIndex],
          key: ValueKey<int>(_currentIndex),
          width: widget.data.sx(140).clamp(120.0, 160.0),
          height: widget.data.sy(140).clamp(120.0, 160.0),
          fit: BoxFit.contain,
          colorFilter: const ColorFilter.mode(
            Colors.white,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}
