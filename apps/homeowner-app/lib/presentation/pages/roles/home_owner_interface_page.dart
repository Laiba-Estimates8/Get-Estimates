import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

final ValueNotifier<int> _homeBannerIndex = ValueNotifier<int>(0);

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
        return Stack(
          children: [
            SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                0,
                0,
                0,
                bottomNavHeight + data.sy(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HeroSection(data: data),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      contentHorizontalPadding,
                      0,
                      contentHorizontalPadding,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _QuickTabs(
                          data: data,
                          onChanged: (index) async {
                            if (index != null) {
                              await _navigateFromQuickTab(context, index);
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
                              SizedBox(height: data.sy(10).clamp(8.0, 14.0)),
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
                ],
              ),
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

class _HeroSection extends StatelessWidget {
  const _HeroSection({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    final isTablet = data.width >= 700;
    final dotsHeight = data.sy(9).clamp(7.0, 9.0);
    final sliderTop = data.sy(186).clamp(172.0, 198.0);
    final sliderHeight = isTablet
        ? data.sy(210).clamp(180.0, 250.0)
        : data.sy(165).clamp(150.0, 176.0);
    final sliderDotsTop = sliderTop + sliderHeight + data.sy(8);
    final heroHeight =
        sliderDotsTop + dotsHeight + (isTablet ? data.sy(24) : data.sy(8));
    final logoWidth = data.sx(152).clamp(128.0, 152.0).roundToDouble();
    final logoHeight = data.sy(49).clamp(42.0, 49.0).roundToDouble();

    return SizedBox(
      height: heroHeight,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: isTablet
                ? data.sy(152).clamp(132.0, 188.0)
                : data.sy(112).clamp(96.0, 118.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00F2F4F3), Color(0xFFF2F4F3)],
                  stops: [0.0, 0.55],
                ),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(data.sr(18)),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: data.sy(286).clamp(252.0, 298.0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('app_config')
                      .doc('home_owner_categories')
                      .snapshots(),
                  builder: (context, snapshot) {
                    final data = snapshot.data?.data();
                    final url = (data?['app_pictures']?['homeowner']
                                ?['homepage_hero_header_image']?['imageUrl'])
                            as String? ??
                        '';
                    if (url.trim().isNotEmpty) {
                      return Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Image.asset(
                            'assets/images/home_owner_header_bg.png',
                            fit: BoxFit.cover,
                          );
                        },
                      );
                    }
                    return Image.asset(
                      'assets/images/home_owner_header_bg.png',
                      fit: BoxFit.cover,
                    );
                  },
                ),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xFF000000), Color(0x00000000)],
                      stops: [0.0, 1.0],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: data.sx(21).clamp(14.0, 24.0),
            top: data.sy(30).clamp(20.0, 38.0),
            child: SizedBox(
              width: logoWidth,
              height: logoHeight,
              child: Image.asset(
                'assets/images/home_owner_logo.png',
                fit: BoxFit.contain,
                alignment: Alignment.centerLeft,
                filterQuality: FilterQuality.high,
                isAntiAlias: true,
                errorBuilder: (context, error, stackTrace) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'ESTIMATES',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: data.sp(14).clamp(11.0, 14.0),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Positioned(
            right: data.sx(12),
            top: data.sy(30).clamp(20.0, 38.0),
            height: data.sy(49).clamp(42.0, 49.0),
            child: Row(
              children: [
                InkWell(
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed(AppRouter.homeOwnerNotification),
                  borderRadius: BorderRadius.circular(data.sr(20)),
                  child: Padding(
                    padding: EdgeInsets.all(data.sr(4)),
                    child: Icon(
                      Icons.notifications_none,
                      color: Colors.white,
                      size: data.sr(28).clamp(24.0, 28.0),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: data.sx(60).clamp(36.0, 64.0),
            right: data.sx(32).clamp(20.0, 36.0),
            top: data.sy(94).clamp(80.0, 106.0),
            height: data.sy(34).clamp(28.0, 34.0),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: _DelayedTypingGreeting(
                text: 'Hi Burhan Sharif!',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: data.sp(33).clamp(22.0, 33.0),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: sliderTop + data.sy(14),
            child: SizedBox(
              height: isTablet
                  ? data.sy(128).clamp(112.0, 150.0)
                  : data.sy(92).clamp(82.0, 92.0),
              child: Image.asset(
                'assets/images/home_owner_banner_back_gradient.png',
                fit: BoxFit.fill,
              ),
            ),
          ),
          Positioned(
            left: (data.width - data.sx(311)) / 2,
            top: sliderTop,
            child: SizedBox(
              width: data.sx(311),
              height: sliderHeight,
              child: _PromoBannerSlider(data: data),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: sliderDotsTop,
            child: ValueListenableBuilder<int>(
              valueListenable: _homeBannerIndex,
              builder: (context, activeIndex, _) {
                return SizedBox(
                  width: data.sx(57).clamp(48.0, 57.0),
                  height: data.sy(9).clamp(7.0, 9.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (index) {
                      final isActive = index == activeIndex;
                      return Padding(
                        padding: EdgeInsets.only(
                          right: index == 2 ? 0 : data.sx(15).clamp(10.0, 15.0),
                        ),
                        child: Container(
                          width: data.sr(9).clamp(7.0, 9.0),
                          height: data.sr(9).clamp(7.0, 9.0),
                          decoration: BoxDecoration(
                            color: isActive
                                ? const Color(0xFF4E8F70)
                                : const Color(0xFFE4E4E4),
                            shape: BoxShape.circle,
                          ),
                        ),
                      );
                    }),
                  ),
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
      return SizedBox(
        height: data.sy(106).clamp(96.0, 120.0),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(tabs.length, (index) {
              return Padding(
                padding: EdgeInsets.only(
                  right: index == tabs.length - 1 ? 0 : tabGap,
                ),
                child: tabs[index],
              );
            }),
          ),
        ),
      );
    }

    return SizedBox(
      height: data.sy(102).clamp(94.0, 114.0),
      child: ListView.separated(
        padding: EdgeInsets.zero,
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        itemCount: tabsData.length,
        separatorBuilder: (context, index) => const SizedBox.shrink(),
        itemBuilder: (context, index) => tabs[index],
      ),
    );
  }
}

class _PromoBannerSlider extends StatefulWidget {
  const _PromoBannerSlider({required this.data});

  final ResponsivePageData data;

  @override
  State<_PromoBannerSlider> createState() => _PromoBannerSliderState();
}

class _DelayedTypingGreeting extends StatefulWidget {
  const _DelayedTypingGreeting({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_DelayedTypingGreeting> createState() => _DelayedTypingGreetingState();
}

class _DelayedTypingGreetingState extends State<_DelayedTypingGreeting> {
  Timer? _replayTimer;
  Timer? _typingTimer;
  int _visibleChars = 0;

  @override
  void initState() {
    super.initState();
    _restartTypingCycle();
    _replayTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      _restartTypingCycle();
    });
  }

  void _restartTypingCycle() {
    _typingTimer?.cancel();
    setState(() {
      _visibleChars = 0;
    });
    _startTyping();
  }

  void _startTyping() {
    _typingTimer = Timer.periodic(const Duration(milliseconds: 85), (timer) {
      if (!mounted) return;
      if (_visibleChars >= widget.text.length) {
        timer.cancel();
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
    if (oldWidget.text != widget.text) {
      _restartTypingCycle();
    }
  }

  @override
  void dispose() {
    _replayTimer?.cancel();
    _typingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleText = widget.text.substring(0, _visibleChars);
    return Text(visibleText, maxLines: 1, style: widget.style);
  }
}

class _PromoBannerSliderState extends State<_PromoBannerSlider> {
  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentPage = 0;

  static const _banners = [
    'assets/images/onboarding_page_2_hero.png',
    'assets/images/young_logo_bg.png',
    'assets/images/ls_page_1_bg.png',
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextPage = (_currentPage + 1) % 3;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOut,
      );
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(data.sr(12)),
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('app_config')
            .doc('home_owner_categories')
            .snapshots(),
        builder: (context, snapshot) {
          final doc = snapshot.data?.data();
          final home = doc?['app_pictures']?['homeowner'];
          String bannerUrl(int i) =>
              (home?['homepage_ad_banner_$i']?['imageUrl'] as String?) ?? '';
          final banners = List.generate(3, (i) => bannerUrl(i).trim());

          return PageView.builder(
            controller: _pageController,
            itemCount: 3,
            onPageChanged: (index) {
              _homeBannerIndex.value = index;
              setState(() => _currentPage = index);
            },
            itemBuilder: (context, index) {
              final url = banners[index];
              final leftImage = url.isNotEmpty
                  ? Image.network(
                      url,
                      fit: BoxFit.cover,
                      height: double.infinity,
                      errorBuilder: (context, error, stackTrace) {
                        return Image.asset(
                          _banners[index],
                          fit: BoxFit.cover,
                          height: double.infinity,
                        );
                      },
                    )
                  : Image.asset(
                      _banners[index],
                      fit: BoxFit.cover,
                      height: double.infinity,
                    );

              return Container(
                color: Colors.black,
                child: Row(
                  children: [
                    Expanded(flex: 11, child: leftImage),
                    Expanded(
                      flex: 9,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x33000000), Color(0xFF000000)],
                          ),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          data.sx(10),
                          data.sy(18),
                          data.sx(10),
                          data.sy(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Winter Sale',
                              style: TextStyle(
                                color: const Color(0xFFF5F5F3),
                                fontWeight: FontWeight.w500,
                                fontSize: data.sp(12).clamp(9.0, 12.0),
                              ),
                            ),
                            SizedBox(height: data.sy(4)),
                            Text(
                              '50% OFF',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: data.sp(30).clamp(16.0, 30.0),
                                height: 1,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: data.sx(12),
                                vertical: data.sy(6),
                              ),
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGrGradient,
                                borderRadius: BorderRadius.circular(data.sr(8)),
                              ),
                              child: Text(
                                'Book now',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: data.sp(10).clamp(8.0, 10.0),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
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
    return SizedBox(
      width: data.sx(98).clamp(92.0, 106.0),
      child: Column(
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(data.sr(12)),
            child: Container(
              width: data.sx(83).clamp(83.0, 83.0),
              height: data.sy(60).clamp(60.0, 60.0),
              decoration: BoxDecoration(
                color: selected ? null : Colors.white,
                gradient: selected ? AppColors.primaryGrGradient : null,
                borderRadius: BorderRadius.circular(data.sr(12)),
                border: Border.all(color: const Color(0xFFE0E3E1)),
              ),
              child: Center(
                child: SizedBox(
                  width: data.sr(34).clamp(28.0, 34.0),
                  height: data.sr(34).clamp(28.0, 34.0),
                  child: pngAsset != null
                      ? Image.asset(
                          pngAsset!,
                          fit: BoxFit.contain,
                          color: selected
                              ? Colors.white
                              : const Color(0xFF4B8F6F),
                          colorBlendMode: BlendMode.srcIn,
                          errorBuilder: (context, error, stackTrace) {
                            return SvgPicture.asset(
                              svgAsset,
                              fit: BoxFit.contain,
                              colorFilter: ColorFilter.mode(
                                selected
                                    ? Colors.white
                                    : const Color(0xFF4B8F6F),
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
              ),
            ),
          ),
          SizedBox(height: data.sy(6)),
          SizedBox(
            height: data.sy(28).clamp(24.0, 32.0),
            child: Center(
              child: Text(
                label,
                maxLines: 2,
                softWrap: true,
                overflow: TextOverflow.visible,
                style: TextStyle(
                  color: const Color(0xFF202020),
                  fontSize: data.sp(10).clamp(9.0, 11.0),
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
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
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (index) =>
                      setState(() => _currentIndex = index),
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
    return Container(
      margin: EdgeInsets.symmetric(horizontal: data.sx(6)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(data.sr(20)),
        border: Border.all(color: const Color(0x220F172A), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0x22000000),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(data.sr(20)),
        child: _loadedFromGallery
            ? Image.network(
                imageAsset,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  final fallback = _fallbackSlides[_random.nextInt(
                    _fallbackSlides.length,
                  )];
                  return Image.asset(fallback, fit: BoxFit.cover);
                },
              )
            : Image.asset(imageAsset, fit: BoxFit.cover),
      ),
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
