import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerProjectBidsPage extends StatelessWidget {
  const HomeOwnerProjectBidsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static const _bids = [
    _BidData(
      bidderName: 'Ali Hassan',
      companyName: 'Premium Windows Co.',
      yourBudget: 'PKR 1,250',
      quotedPrice: 'PKR -3,750',
      differenceText: '-5,000 PKR (-400.0%)',
      proposal:
          'We specialize in high-quality window installations with premium materials. '
          'Our team has 15 years of experience and we guarantee customer satisfaction. '
          'All materials are imported and come with 5-year warranty.',
      submittedText: 'Submitted 2 hours ago',
    ),
    _BidData(
      bidderName: 'Ali Hassan',
      companyName: 'Premium Windows Co.',
      yourBudget: 'PKR 1,250',
      quotedPrice: 'PKR -3,750',
      differenceText: '-5,000 PKR (-400.0%)',
      proposal:
          'We specialize in high-quality window installations with premium materials. '
          'Our team has 15 years of experience and we guarantee customer satisfaction. '
          'All materials are imported and come with 5-year warranty.',
      submittedText: 'Submitted 2 hours ago',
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
        return Stack(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                data.sx(16),
                data.sy(59),
                data.sx(16),
                data.stackedHomeOwnerNavContentBottomPad,
              ),
              child: Column(
                children: [
                  _buildTopBar(context, data),
                  SizedBox(height: data.sy(16)),
                  Expanded(
                    child: ListView(
                      physics: const ClampingScrollPhysics(),
                      children: [
                        _buildEstimateCard(data),
                        SizedBox(height: data.sy(16)),
                        _buildReceivedBidsHeader(data),
                        SizedBox(height: data.sy(12)),
                        for (int i = 0; i < _bids.length; i++) ...[
                          _buildBidCard(data, _bids[i]),
                          if (i != _bids.length - 1)
                            SizedBox(height: data.sy(12)),
                        ],
                        SizedBox(height: data.sy(16)),
                        _buildNoteCard(data),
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
                activeTab: HomeOwnerNavTab.projects,
                onTabSelected: (i) =>
                    HomeOwnerBottomNav.navigateToDashboardTab(context, i),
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
            onTap: () => Navigator.of(context).pop(),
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
                  'Fabricator Bids',
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: const Color(0xFF0A0A0A),
                    fontSize: data.sp(28).clamp(22.0, 28.0),
                    fontWeight: FontWeight.w600,
                    height: 24 / 28,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEstimateCard(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(24),
        data.sy(24),
        data.sx(24),
        data.sy(24),
      ),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGrGradient,
        borderRadius: BorderRadius.circular(data.sr(14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your Estimate',
            style: TextStyle(
              color: Colors.white,
              fontSize: data.sp(18).clamp(16.0, 18.0),
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: data.sy(14)),
          _estimateLabelValue(
            data,
            label: 'Project',
            value: '2 Windows - Double Glazed',
          ),
          SizedBox(height: data.sy(10)),
          Row(
            children: [
              Expanded(
                child: _estimateLabelValue(
                  data,
                  label: 'Quantity',
                  value: '2 windows',
                ),
              ),
              SizedBox(width: data.sx(16)),
              Expanded(
                child: _estimateLabelValue(
                  data,
                  label: 'Your Budget',
                  value: 'PKR 1,250',
                  rightAlign: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _estimateLabelValue(
    ResponsivePageData data, {
    required String label,
    required String value,
    bool rightAlign = false,
  }) {
    return Column(
      crossAxisAlignment: rightAlign
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          textAlign: rightAlign ? TextAlign.right : TextAlign.left,
          style: TextStyle(
            color: Colors.white,
            fontSize: data.sp(14).clamp(12.0, 14.0),
            fontWeight: FontWeight.w400,
          ),
        ),
        Text(
          value,
          textAlign: rightAlign ? TextAlign.right : TextAlign.left,
          style: TextStyle(
            color: const Color(0xFFF0F0F0),
            fontSize: data.sp(16).clamp(14.0, 16.0),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildReceivedBidsHeader(ResponsivePageData data) {
    return Row(
      children: [
        Text(
          'Received Bids',
          style: TextStyle(
            color: const Color(0xFF101828),
            fontSize: data.sp(20).clamp(18.0, 20.0),
            fontWeight: FontWeight.w400,
          ),
        ),
        const Spacer(),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(8),
            vertical: data.sy(2),
          ),
          decoration: BoxDecoration(
            color: const Color(0x1A7A8391),
            borderRadius: BorderRadius.circular(data.sr(8)),
          ),
          child: Text(
            '3 bids',
            style: TextStyle(
              color: const Color(0xFF4A5565),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBidCard(ResponsivePageData data, _BidData bid) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(20)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.1),
          width: 0.7,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          bid.bidderName,
                          style: TextStyle(
                            color: const Color(0xFF101828),
                            fontSize: data.sp(16).clamp(14.0, 16.0),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(width: data.sx(6)),
                        const Icon(
                          Icons.verified_rounded,
                          size: 16,
                          color: Color(0xFF00A63E),
                        ),
                      ],
                    ),
                    SizedBox(height: data.sy(4)),
                    Text(
                      bid.companyName,
                      style: TextStyle(
                        color: const Color(0xFF4A5565),
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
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
            ],
          ),
          SizedBox(height: data.sy(16)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(data.sx(16)),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _miniMetric(
                        data,
                        label: 'Your Budget',
                        value: bid.yourBudget,
                        valueColor: const Color(0xFF101828),
                      ),
                    ),
                    SizedBox(width: data.sx(16)),
                    Expanded(
                      child: _miniMetric(
                        data,
                        label: 'Quoted Price',
                        value: bid.quotedPrice,
                        valueColor: const Color(0xFF4A5565),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: data.sy(10)),
                Divider(height: 1, color: Colors.black.withValues(alpha: 0.1)),
                SizedBox(height: data.sy(10)),
                Row(
                  children: [
                    Text(
                      'Difference:',
                      style: TextStyle(
                        color: const Color(0xFF4A5565),
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      bid.differenceText,
                      style: TextStyle(
                        color: const Color(0xFF00A63E),
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: data.sy(12)),
          Text(
            'Proposal:',
            style: TextStyle(
              color: const Color(0xFF4A5565),
              fontSize: data.sp(14).clamp(12.0, 14.0),
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(data.sx(13)),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(data.sr(10)),
              border: Border.all(color: const Color(0xFFF3F4F6)),
            ),
            child: Text(
              bid.proposal,
              textAlign: TextAlign.justify,
              style: TextStyle(
                color: const Color(0xFF364153),
                fontSize: data.sp(13).clamp(12.0, 13.0),
                fontWeight: FontWeight.w400,
                height: 1.45,
              ),
            ),
          ),
          SizedBox(height: data.sy(10)),
          Text(
            bid.submittedText,
            style: TextStyle(
              color: const Color(0xFF6A7282),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: data.sy(10)),
          SizedBox(
            width: double.infinity,
            height: data.sy(40).clamp(38.0, 42.0),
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
                      Icons.check_circle_outline_rounded,
                      color: Colors.white,
                      size: data.sr(16),
                    ),
                    SizedBox(width: data.sx(8)),
                    Text(
                      'Accept Bid',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(14).clamp(12.0, 14.0),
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

  Widget _miniMetric(
    ResponsivePageData data, {
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF6A7282),
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: data.sp(16).clamp(14.0, 16.0),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildNoteCard(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(24)),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: const Color(0xFF4C8F70), width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
            ).createShader(bounds),
            child: Text(
              'Note:',
              style: TextStyle(
                color: Colors.white,
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(height: data.sy(6)),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
            ).createShader(bounds),
            child: Text(
              'Review each bid carefully. Consider both price and fabricator '
              'rating/experience. Contact fabricators directly if you need '
              'more information before accepting.',
              style: TextStyle(
                color: Colors.white,
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w400,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BidData {
  const _BidData({
    required this.bidderName,
    required this.companyName,
    required this.yourBudget,
    required this.quotedPrice,
    required this.differenceText,
    required this.proposal,
    required this.submittedText,
  });

  final String bidderName;
  final String companyName;
  final String yourBudget;
  final String quotedPrice;
  final String differenceText;
  final String proposal;
  final String submittedText;
}
