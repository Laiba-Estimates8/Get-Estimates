import 'dart:async';
import 'dart:ui';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/fabricator/fabricator_bid_chat_navigation.dart';
import 'package:app/core/fabricator/fabricator_bid_projects_repository.dart';
import 'package:app/core/fabricator/fabricator_submitted_bids_store.dart';
import 'package:app/core/fabricator/fabricator_category_map.dart';
import 'package:app/core/fabricator/fabricator_project_feed.dart';
import 'package:app/core/fabricator/saved_projects_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/presentation/widgets/fabricator_my_project_card.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class FabricatorInterfacePage extends StatelessWidget {
  const FabricatorInterfacePage({super.key});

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
  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF2F4F3),
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        final estimatePreview = _homeEstimates.take(4).toList();
        final isTablet = data.width >= 700;
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        final contentHorizontalPadding = isTablet
            ? (data.width * 0.06).clamp(24.0, 64.0).toDouble()
            : data.sx(32).clamp(20.0, 32.0).toDouble();
        final estimatorWidth = (data.width - (contentHorizontalPadding * 2))
            .clamp(260.0, 980.0)
            .toDouble();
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
                              '${_homeEstimates.length} Folders',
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
                          itemCount: estimatePreview.length,
                          separatorBuilder: (context, index) =>
                              SizedBox(height: data.sy(10).clamp(8.0, 14.0)),
                          itemBuilder: (context, index) {
                            final item = estimatePreview[index];
                            return _EstimateListTile(
                              data: data,
                              designId: item.designId,
                              title: item.title,
                              dateText: item.dateText,
                            );
                          },
                        ),
                        SizedBox(height: data.sy(16).clamp(12.0, 18.0)),
                        StreamBuilder<List<FabricatorProjectCardData>>(
                          stream: FabricatorBidProjectsRepository.instance
                              .watchMyBidProjectCards(),
                          builder: (context, fsSnap) {
                            final firestoreBids =
                                fsSnap.data ?? const <FabricatorProjectCardData>[];
                            return ValueListenableBuilder<
                              List<FabricatorProjectCardData>
                            >(
                              valueListenable: FabricatorSubmittedBidsStore
                                  .instance
                                  .projectsListenable,
                              builder: (context, submittedFromBid, _) {
                                return ValueListenableBuilder<
                                  List<SavedProjectEntry>
                                >(
                                  valueListenable: SavedProjectsStore
                                      .instance
                                      .projectsListenable,
                                  builder: (context, savedProjects, _) {
                                    final mergedProjects =
                                        buildFabricatorProjectFeed(
                                      savedProjects,
                                      submittedFromBid,
                                      firestoreBids,
                                    );
                                final allActiveProjects = mergedProjects
                                    .where(isFabricatorProjectActive)
                                    .toList();
                                final activeProjects = allActiveProjects
                                    .take(4)
                                    .toList();

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'My Projects',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: data
                                                .sp(18)
                                                .clamp(14.0, 18.0),
                                            color: const Color(0xFF101010),
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '${allActiveProjects.length} Active',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w400,
                                            fontSize: data
                                                .sp(11)
                                                .clamp(9.0, 11.0),
                                            color: const Color(0xFF6B6B6B),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: data.sy(8)),
                                    if (activeProjects.isEmpty)
                                      Padding(
                                        padding: EdgeInsets.only(
                                          top: data.sy(4),
                                          bottom: data.sy(4),
                                        ),
                                        child: Text(
                                          'No Active Projects',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w400,
                                            fontSize: data
                                                .sp(14)
                                                .clamp(12.0, 14.0),
                                            color: const Color(0xFF6B6B6B),
                                          ),
                                        ),
                                      )
                                    else
                                      ListView.separated(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: activeProjects.length,
                                        separatorBuilder: (context, index) =>
                                            SizedBox(
                                              height: data
                                                  .sy(10)
                                                  .clamp(8.0, 14.0),
                                            ),
                                        itemBuilder: (context, index) {
                                          final item = activeProjects[index];
                                          return FabricatorMyProjectCard(
                                            data: data,
                                            item: item,
                                            statusLabel: 'Active',
                                            showChat: true,
                                            compact: true,
                                            onChatTap: () =>
                                                openFabricatorBidVendorChat(
                                              context,
                                              bidProjectId: item.designId,
                                              peerTitle:
                                                  (item.customerName != null &&
                                                      item.customerName!
                                                          .trim()
                                                          .isNotEmpty)
                                                  ? item.customerName!
                                                  : item.title,
                                            ),
                                          );
                                        },
                                      ),
                                  ],
                                );
                                  },
                                );
                              },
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
              child: FabricatorBottomNav(
                data: data,
                activeTab: FabricatorNavTab.home,
              ),
            ),
          ],
        );
      },
    );
  }
}

void showVettingPopup(BuildContext context, ResponsivePageData data) {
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
                                                  'Railings & Grills',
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
    final contentHorizontalPadding = isTablet
        ? (data.width * 0.06).clamp(24.0, 64.0).toDouble()
        : data.sx(32).clamp(20.0, 32.0).toDouble();
    final ctaTop = data.sy(196).clamp(182.0, 212.0);
    final ctaWidth = (data.width - (contentHorizontalPadding * 2))
        .clamp(260.0, 980.0)
        .toDouble();
    final ctaButtonHeight = isTablet
        ? data.sy(52).clamp(46.0, 58.0)
        : data.sy(44).clamp(40.0, 48.0);
    final ctaGap = data.sy(8).clamp(6.0, 10.0);
    final ctaBlockHeight = (ctaButtonHeight * 2) + ctaGap;
    final heroHeight = ctaTop + ctaBlockHeight + data.sy(20).clamp(12.0, 24.0);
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
                ? data.sy(168).clamp(146.0, 202.0)
                : data.sy(126).clamp(108.0, 140.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x00F2F4F3),
                    Color(0xBFF2F4F3),
                    Color(0xFFF2F4F3),
                  ],
                  stops: [0.0, 0.72, 1.0],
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
                Image.asset(
                  'assets/images/fabricator_header_bg.png',
                  fit: BoxFit.cover,
                ),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x8A000000),
                        Color(0x5A000000),
                        Color(0x26000000),
                      ],
                      stops: [0.0, 0.42, 1.0],
                    ),
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Color(0xF2000000),
                        Color(0x99000000),
                        Color(0x00000000),
                      ],
                      stops: [0.0, 0.46, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: SizedBox(
                    height: isTablet
                        ? data.sy(134).clamp(116.0, 156.0)
                        : data.sy(96).clamp(84.0, 112.0),
                    child: Image.asset(
                      'assets/images/home_owner_banner_back_gradient.png',
                      fit: BoxFit.fill,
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
                'assets/images/fabricator_logo.png',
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
                  ).pushNamed(AppRouter.fabricatorNotification),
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
            top: ctaTop,
            child: SizedBox(
              height: isTablet
                  ? data.sy(166).clamp(142.0, 190.0)
                  : data.sy(132).clamp(112.0, 150.0),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x28000000),
                      Color(0x52000000),
                      Color(0x82F2F4F3),
                      Color(0xFFF2F4F3),
                    ],
                    stops: [0.0, 0.36, 0.78, 1.0],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: (data.width - ctaWidth) / 2,
            top: ctaTop,
            child: SizedBox(
              width: ctaWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _HeroActionButton(
                    data: data,
                    height: ctaButtonHeight,
                    label: 'Bid on Estimates',
                    icon: Icons.gavel_rounded,
                    textColor: const Color(0xFF4E8F70),
                    usePrimaryGradientForeground: true,
                    backgroundColor: Colors.white,
                    borderColor: const Color(0xFFD7DDD9),
                    onTap: () {
                      Navigator.of(
                        context,
                      ).pushNamed(AppRouter.fabricatorEstimates);
                    },
                  ),
                  SizedBox(height: ctaGap),
                  _HeroActionButton(
                    data: data,
                    height: ctaButtonHeight,
                    label: "Let's Calculate",
                    icon: Icons.calculate_outlined,
                    textColor: Colors.white,
                    backgroundColor: const Color(0xFF4E8F70),
                    usePrimaryGradientBackground: true,
                    borderColor: Colors.transparent,
                    onTap: () {
                      Navigator.of(
                        context,
                      ).pushNamed(AppRouter.fabricatorLetsCalculate);
                    },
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
    final tabsData = FabricatorCategoryMap.mainCategories;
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

class _HeroActionButton extends StatelessWidget {
  const _HeroActionButton({
    required this.data,
    required this.height,
    required this.label,
    required this.icon,
    required this.textColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.onTap,
    this.usePrimaryGradientForeground = false,
    this.usePrimaryGradientBackground = false,
  });

  final ResponsivePageData data;
  final double height;
  final String label;
  final IconData icon;
  final Color textColor;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onTap;
  final bool usePrimaryGradientForeground;
  final bool usePrimaryGradientBackground;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(18)),
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            color: usePrimaryGradientBackground ? null : backgroundColor,
            gradient: usePrimaryGradientBackground
                ? AppColors.primaryGrGradient
                : null,
            borderRadius: BorderRadius.circular(data.sr(18)),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: const Color(0x26000000),
                blurRadius: data.sr(10),
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              usePrimaryGradientForeground
                  ? ShaderMask(
                      shaderCallback: (bounds) {
                        return AppColors.primaryGrGradient.createShader(bounds);
                      },
                      blendMode: BlendMode.srcIn,
                      child: Icon(
                        icon,
                        color: Colors.white,
                        size: data.sr(24).clamp(20.0, 24.0),
                      ),
                    )
                  : Icon(
                      icon,
                      color: textColor,
                      size: data.sr(24).clamp(20.0, 24.0),
                    ),
              SizedBox(width: data.sx(12).clamp(8.0, 12.0)),
              usePrimaryGradientForeground
                  ? ShaderMask(
                      shaderCallback: (bounds) {
                        return AppColors.primaryGrGradient.createShader(bounds);
                      },
                      blendMode: BlendMode.srcIn,
                      child: Text(
                        label,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: data.sp(16).clamp(14.0, 18.0),
                          height: 1,
                        ),
                      ),
                    )
                  : Text(
                      label,
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w700,
                        fontSize: data.sp(16).clamp(14.0, 18.0),
                        height: 1,
                      ),
                    ),
            ],
          ),
        ),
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

class _EstimatorCardState extends State<_EstimatorCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _gradientController;

  @override
  void initState() {
    super.initState();
    _gradientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _gradientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final isTablet = widget.isTablet;
    return AnimatedBuilder(
      animation: _gradientController,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_gradientController.value);
        final begin = Alignment(-1 + (t * 2), -1);
        final end = Alignment(1 - (t * 2), 1);
        final pulse = 1 - ((t * 2) - 1).abs();
        final ringScale = 1 + (0.16 * pulse);
        final sparkleOpacity = 0.35 + (0.65 * pulse);
        return Container(
          height: isTablet
              ? data.sy(222).clamp(200.0, 250.0)
              : data.sy(176).clamp(162.0, 200.0),
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(12).clamp(10.0, 14.0),
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: begin,
              end: end,
              colors: const [Color(0xFF4C8F70), Color(0xFF3A7057)],
            ),
            borderRadius: BorderRadius.circular(data.sr(16)),
            boxShadow: [
              BoxShadow(
                color: const Color(0x22000000),
                blurRadius: data.sr(12),
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              Align(
                alignment: const Alignment(0, 0.42),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: data.sr(106).clamp(96.0, 120.0),
                      height: data.sr(106).clamp(96.0, 120.0),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.scale(
                            scale: ringScale,
                            child: Container(
                              width: data.sr(75).clamp(69.0, 84.0),
                              height: data.sr(75).clamp(69.0, 84.0),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  width: data.sr(2).clamp(1.4, 2.2),
                                ),
                              ),
                            ),
                          ),
                          _CelebrationSparkle(
                            alignment: const Alignment(0.0, -0.95),
                            size: data.sr(5).clamp(3.8, 5.6),
                            opacity: sparkleOpacity,
                          ),
                          _CelebrationSparkle(
                            alignment: const Alignment(0.72, -0.62),
                            size: data.sr(4).clamp(3.0, 4.8),
                            opacity: sparkleOpacity * 0.92,
                          ),
                          _CelebrationSparkle(
                            alignment: const Alignment(-0.76, -0.56),
                            size: data.sr(4).clamp(3.0, 4.8),
                            opacity: sparkleOpacity * 0.9,
                          ),
                          _CelebrationSparkle(
                            alignment: const Alignment(0.83, 0.04),
                            size: data.sr(3.5).clamp(2.8, 4.2),
                            opacity: sparkleOpacity * 0.8,
                          ),
                          _CelebrationSparkle(
                            alignment: const Alignment(-0.86, 0.08),
                            size: data.sr(3.5).clamp(2.8, 4.2),
                            opacity: sparkleOpacity * 0.8,
                          ),
                          Container(
                            width: data.sr(75).clamp(69.0, 84.0),
                            height: data.sr(75).clamp(69.0, 84.0),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.workspace_premium_rounded,
                              color: const Color(0xFFF2B01E),
                              size: data.sr(40).clamp(36.0, 45.0),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: data.sy(14).clamp(10.0, 16.0)),
                    Text(
                      'Get 3 months FREE membership!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: data.sp(16).clamp(14.0, 17.0),
                      ),
                    ),
                    SizedBox(height: data.sy(3).clamp(2.0, 4.0)),
                    Text(
                      'Become a member now for just Rs 999 PKR',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFFF3F4F6),
                        fontWeight: FontWeight.w400,
                        fontSize: data.sp(11).clamp(9.0, 12.0),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CelebrationSparkle extends StatelessWidget {
  const _CelebrationSparkle({
    required this.alignment,
    required this.size,
    required this.opacity,
  });

  final Alignment alignment;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: 0.78,
          child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              color: Color(0xFFFFFFFF),
              shape: BoxShape.rectangle,
            ),
          ),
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
              AppRouter.fabricatorEstimatePreview,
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
