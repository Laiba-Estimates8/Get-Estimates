import 'package:app/core/fabricator/fabricator_bid_chat_navigation.dart';
import 'package:app/core/fabricator/fabricator_bid_engagement_store.dart';
import 'package:app/core/fabricator/fabricator_project_feed.dart';
import 'package:app/core/fabricator/fabricator_submitted_bids_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

FabricatorProjectCardData _pendingProjectFromBiddable(_BiddableEstimateData e) {
  return FabricatorProjectCardData(
    designId: e.designId,
    title: e.title.replaceAll('\n', ' '),
    status: 'Pending',
    location: e.customerName,
    customerName: e.customerName,
    windowsText: e.windowsText,
    sizeText: e.sizeText,
    tags: e.tags,
    budgetText: e.budgetText,
    estimatesText: 'Awaiting customer response',
    dateText: e.postedAgoText,
    postedAgoText: e.postedAgoText,
  );
}

void _onBidNowFromEstimatesPage(
  BuildContext context,
  _BiddableEstimateData estimate,
) {
  FabricatorBidEngagementStore.instance.markBidNowTapped();
  FabricatorSubmittedBidsStore.instance.recordBidNowSubmission(
    bidListingId: estimate.designId,
    pendingProjectCard: _pendingProjectFromBiddable(estimate),
  );
  Navigator.of(context).pushNamed(AppRouter.fabricatorSubmitBid);
}

class FabricatorProjectBidsPage extends StatelessWidget {
  const FabricatorProjectBidsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static const _estimates = [
    _BiddableEstimateData(
      designId: 'fabricator-open-bid-1',
      title: 'Modern Sliding Windows\nfor Living Room',
      customerName: 'Ahmed Khan',
      daysLeftText: '5 days left',
      windowsText: '4 windows',
      sizeText: '1.5 × 2 m',
      tags: ['White', 'Sliding', 'Double Glazing'],
      budgetText: 'PKR 85,000',
      postedAgoText: '2 hours ago',
    ),
    _BiddableEstimateData(
      designId: 'fabricator-open-bid-2',
      title: 'Modern Sliding Windows\nfor Living Room',
      customerName: 'Ahmed Khan',
      daysLeftText: '5 days left',
      windowsText: '4 windows',
      sizeText: '1.5 × 2 m',
      tags: ['White', 'Sliding', 'Double Glazing'],
      budgetText: 'PKR 85,000',
      postedAgoText: '2 hours ago',
    ),
    _BiddableEstimateData(
      designId: 'fabricator-open-bid-3',
      title: 'Modern Sliding Windows\nfor Living Room',
      customerName: 'Ahmed Khan',
      daysLeftText: '5 days left',
      windowsText: '4 windows',
      sizeText: '1.5 × 2 m',
      tags: ['White', 'Sliding', 'Double Glazing'],
      budgetText: 'PKR 85,000',
      postedAgoText: '2 hours ago',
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
                bottomNavHeight + data.sy(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(context, data),
                  SizedBox(height: data.sy(14)),
                  _buildSearchBar(data),
                  SizedBox(height: data.sy(20)),
                  Expanded(
                    child: ValueListenableBuilder<Set<String>>(
                      valueListenable: FabricatorSubmittedBidsStore
                          .instance
                          .hiddenBidListingIdsListenable,
                      builder: (context, hiddenIds, _) {
                        final visible = _estimates
                            .where((e) => !hiddenIds.contains(e.designId))
                            .toList();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${visible.length} estimates available for bidding',
                              style: TextStyle(
                                color: const Color(0xFF4A5565),
                                fontSize: data.sp(24).clamp(14.0, 14.0),
                                fontWeight: FontWeight.w400,
                                height: 20 / 14,
                              ),
                            ),
                            SizedBox(height: data.sy(14)),
                            Expanded(
                              child: visible.isEmpty
                                  ? Center(
                                      child: Text(
                                        'No estimates available for bidding',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: const Color(0xFF6A7282),
                                          fontSize: data
                                              .sp(14)
                                              .clamp(13.0, 14.0),
                                        ),
                                      ),
                                    )
                                  : ListView.separated(
                                      physics: const ClampingScrollPhysics(),
                                      itemCount: visible.length,
                                      separatorBuilder: (_, index) =>
                                          SizedBox(height: data.sy(14)),
                                      itemBuilder: (context, index) {
                                        return _BiddableEstimateCard(
                                          data: data,
                                          estimate: visible[index],
                                        );
                                      },
                                    ),
                            ),
                          ],
                        );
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
              child: FabricatorBottomNav(
                data: data,
                activeTab: FabricatorNavTab.bids,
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
          SizedBox(width: data.sx(10)),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  'Bid on Estimates',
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

  Widget _buildSearchBar(ResponsivePageData data) {
    return Container(
      height: data.sy(49).clamp(47.0, 51.0),
      padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(41)),
        border: Border.all(color: const Color(0xFFD7D7D7)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            size: data.sr(20).clamp(18.0, 20.0),
            color: const Color(0xFF9CA3AF),
          ),
          SizedBox(width: data.sx(6)),
          Expanded(
            child: Text(
              'Search estimates...',
              style: TextStyle(
                color: const Color(0xFF9CA3AF),
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          Icon(
            Icons.tune_rounded,
            size: data.sr(20).clamp(18.0, 20.0),
            color: const Color(0xFF9CA3AF),
          ),
        ],
      ),
    );
  }
}

class _BiddableEstimateCard extends StatelessWidget {
  const _BiddableEstimateCard({required this.data, required this.estimate});

  final ResponsivePageData data;
  final _BiddableEstimateData estimate;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sr(16)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      estimate.title,
                      style: TextStyle(
                        color: const Color(0xFF4A5565),
                        fontSize: data.sp(16).clamp(15.0, 16.0),
                        fontWeight: FontWeight.w600,
                        height: 24 / 16,
                      ),
                    ),
                    SizedBox(height: data.sy(2)),
                    Text(
                      estimate.customerName,
                      style: TextStyle(
                        color: const Color(0xFF4A5565),
                        fontSize: data.sp(14).clamp(13.0, 14.0),
                        fontWeight: FontWeight.w400,
                        height: 20 / 14,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () {
                  Navigator.of(
                    context,
                  ).pushNamed(AppRouter.fabricatorSubmitBid);
                },
                borderRadius: BorderRadius.circular(data.sr(8)),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: data.sx(9),
                    vertical: data.sy(3),
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(data.sr(8)),
                    border: Border.all(
                      color: const Color(0xFFE17100),
                      width: 0.7,
                    ),
                  ),
                  child: Text(
                    estimate.daysLeftText,
                    style: TextStyle(
                      color: const Color(0xFFE17100),
                      fontSize: data.sp(12).clamp(11.0, 12.0),
                      fontWeight: FontWeight.w500,
                      height: 16 / 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(12)),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: data.sr(16),
                      color: const Color(0xFF6B7280),
                    ),
                    SizedBox(width: data.sx(8)),
                    Text(
                      estimate.windowsText,
                      style: TextStyle(
                        color: const Color(0xFF364153),
                        fontSize: data.sp(14).clamp(13.0, 14.0),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.straighten_rounded,
                      size: data.sr(16),
                      color: const Color(0xFF6B7280),
                    ),
                    SizedBox(width: data.sx(8)),
                    Text(
                      estimate.sizeText,
                      style: TextStyle(
                        color: const Color(0xFF364153),
                        fontSize: data.sp(14).clamp(13.0, 14.0),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(10)),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (int i = 0; i < estimate.tags.length; i++) ...[
                  _TagChip(data: data, text: estimate.tags[i]),
                  if (i != estimate.tags.length - 1)
                    SizedBox(width: data.sx(8)),
                ],
              ],
            ),
          ),
          SizedBox(height: data.sy(10)),
          Divider(height: 1, color: const Color(0xFFF3F4F6), thickness: 0.8),
          SizedBox(height: data.sy(10)),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Customer Budget',
                      style: TextStyle(
                        color: const Color(0xFF6A7282),
                        fontSize: data.sp(12).clamp(11.0, 12.0),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Text(
                      estimate.budgetText,
                      style: TextStyle(
                        color: const Color(0xFF00A63E),
                        fontSize: data.sp(30).clamp(20.0, 20.0),
                        fontWeight: FontWeight.w600,
                        height: 28 / 20,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: data.sr(12),
                        color: const Color(0xFF6A7282),
                      ),
                      SizedBox(width: data.sx(4)),
                      Text(
                        estimate.postedAgoText,
                        style: TextStyle(
                          color: const Color(0xFF6A7282),
                          fontSize: data.sp(12).clamp(11.0, 12.0),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: data.sy(6)),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        _onBidNowFromEstimatesPage(context, estimate);
                      },
                      borderRadius: BorderRadius.circular(data.sr(8)),
                      child: Ink(
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGrGradient,
                          borderRadius: BorderRadius.circular(data.sr(8)),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: data.sx(14),
                            vertical: data.sy(6),
                          ),
                          child: Text(
                            'Bid Now',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: data.sp(12).clamp(11.0, 12.0),
                              fontWeight: FontWeight.w600,
                              height: 16 / 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ValueListenableBuilder<bool>(
                valueListenable: FabricatorBidEngagementStore
                    .instance
                    .bidNowTappedListenable,
                builder: (context, showChatButton, _) {
                  if (!showChatButton) return const SizedBox.shrink();
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(width: data.sx(12)),
                      InkWell(
                        onTap: () {
                          openFabricatorBidVendorChat(
                            context,
                            bidProjectId: estimate.designId,
                            peerTitle: estimate.customerName,
                          );
                        },
                        borderRadius: BorderRadius.circular(data.sr(111)),
                        child: Container(
                          width: data.sr(47),
                          height: data.sr(47),
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGrGradient,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(data.sr(11)),
                              topRight: Radius.circular(data.sr(111)),
                              bottomLeft: Radius.circular(data.sr(111)),
                              bottomRight: Radius.circular(data.sr(111)),
                            ),
                          ),
                          child: Center(
                            child: SvgPicture.asset(
                              'assets/images/ChatIcon.svg',
                              width: data.sr(24),
                              height: data.sr(24),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.data, required this.text});

  final ResponsivePageData data;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: data.sy(21).clamp(20.0, 22.0),
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(9),
        vertical: data.sy(2),
      ),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGrGradient,
        borderRadius: BorderRadius.circular(data.sr(8)),
      ),
      child: Center(
        child: Text(
          text,
          style: TextStyle(
            color: Colors.white,
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w500,
            height: 16 / 12,
          ),
        ),
      ),
    );
  }
}

class _BiddableEstimateData {
  const _BiddableEstimateData({
    required this.designId,
    required this.title,
    required this.customerName,
    required this.daysLeftText,
    required this.windowsText,
    required this.sizeText,
    required this.tags,
    required this.budgetText,
    required this.postedAgoText,
  });

  final String designId;
  final String title;
  final String customerName;
  final String daysLeftText;
  final String windowsText;
  final String sizeText;
  final List<String> tags;
  final String budgetText;
  final String postedAgoText;
}
