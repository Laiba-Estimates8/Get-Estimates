import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/saved_estimates_store.dart';
import 'package:app/core/home_owner/saved_projects_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:app/data/services/marketplace_bid_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class HomeOwnerWindowEstimateSummaryPage extends StatefulWidget {
  const HomeOwnerWindowEstimateSummaryPage({
    super.key,
    required this.designId,
    required this.title,
    this.windowEstimates,
    this.previewImageAsset,
    this.materialType = 'UPVC',
    this.managementMode = false,
  });

  final String designId;
  final String title;
  final List<dynamic>? windowEstimates;
  final String? previewImageAsset;
  final String materialType;
  final bool managementMode;

  @override
  State<HomeOwnerWindowEstimateSummaryPage> createState() =>
      _HomeOwnerWindowEstimateSummaryPageState();
}

class _HomeOwnerWindowEstimateSummaryPageState
    extends State<HomeOwnerWindowEstimateSummaryPage>
    with SingleTickerProviderStateMixin {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static const _fallbackPreviewAsset =
      'assets/images/window_estimate_preview.png';

  int _selectedWindowIndex = 0;
  bool _didInit = false;
  bool _showMoreSummaryDetails = false;
  List<String> _windowNames = const ['Window 1', 'Window 2', 'Window 3'];
  List<Map<String, dynamic>> _windowEstimatesData = const [];
  late final AnimationController _estimatedBadgeController;

  @override
  void initState() {
    super.initState();
    _estimatedBadgeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInit) {
      _didInit = true;
      final estimates = widget.windowEstimates;
      if (estimates != null && estimates.isNotEmpty) {
        final storedEstimates = <Map<String, dynamic>>[];
        final labels = <String>[];
        for (int i = 0; i < estimates.length; i++) {
          final entry = estimates[i];
          if (entry is Map<String, dynamic>) {
            storedEstimates.add(Map<String, dynamic>.from(entry));
            final raw = (entry['window_name'] ?? '').toString().trim();
            labels.add(raw.isEmpty ? 'Window ${i + 1}' : raw);
          }
        }
        if (labels.isNotEmpty) {
          _windowNames = labels;
          _windowEstimatesData = storedEstimates;
        }
      }
      if (_windowEstimatesData.length < _windowNames.length) {
        final synced = List<Map<String, dynamic>>.from(_windowEstimatesData);
        while (synced.length < _windowNames.length) {
          synced.add(_emptyWindowEstimate());
        }
        _windowEstimatesData = synced;
      }
    }
    final previewAsset = widget.previewImageAsset ?? _fallbackPreviewAsset;
    precacheImage(AssetImage(previewAsset), context);
  }

  @override
  void dispose() {
    _estimatedBadgeController.dispose();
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
        final footerHeight = data.sy(64).clamp(58.0, 68.0);
        return Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                data.sx(16),
                data.sy(59),
                data.sx(16),
                footerHeight + data.sy(24),
              ),
              child: Column(
                children: [
                  _buildTopBar(data),
                  SizedBox(height: data.sy(24)),
                  _buildWindowTabs(data),
                  SizedBox(height: data.sy(16)),
                  _buildPreviewCard(data),
                  SizedBox(height: data.sy(16)),
                  _buildEstimatedPriceCard(data),
                  SizedBox(height: data.sy(16)),
                  _buildBottomActions(data),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: HomeOwnerBottomNav(
                data: data,
                activeTab: widget.managementMode
                    ? HomeOwnerNavTab.estimates
                    : HomeOwnerNavTab.home,
                includeBottomInset: false,
                disableActiveState: !widget.managementMode,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(ResponsivePageData data) {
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
          SizedBox(width: data.sx(19)),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  'Window Estimate',
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Colors.white,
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

  Widget _buildWindowTabs(ResponsivePageData data) {
    final tabs = <Widget>[
      for (int index = 0; index < _windowNames.length; index++) ...[
        if (index > 0) SizedBox(width: data.sx(12)),
        _buildWindowTab(
          data: data,
          index: index,
          selected: _selectedWindowIndex == index,
        ),
      ],
      SizedBox(width: data.sx(12)),
      _buildAddWindowTab(data),
    ];

    return Center(
      child: SizedBox(
        height: data.sy(90).clamp(84.0, 92.0),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const ClampingScrollPhysics(),
          child: Row(mainAxisSize: MainAxisSize.min, children: tabs),
        ),
      ),
    );
  }

  Widget _buildWindowTab({
    required ResponsivePageData data,
    required int index,
    required bool selected,
  }) {
    final label = _windowNames[index].trim().isEmpty
        ? 'Window ${index + 1}'
        : _windowNames[index].trim();
    return SizedBox(
      width: data.sx(95.33).clamp(92.0, 102.0),
      child: InkWell(
        onTap: () => _onWindowTabTap(index),
        borderRadius: BorderRadius.circular(data.sr(14)),
        child: Container(
          decoration: BoxDecoration(
            gradient: selected ? AppColors.primaryGrGradient : null,
            color: selected ? null : Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : Colors.white.withValues(alpha: 0.6),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: data.sx(6)),
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFF4A5565),
                  fontSize: data.sp(12).clamp(11.0, 12.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddWindowTab(ResponsivePageData data) {
    return SizedBox(
      width: data.sx(95.33).clamp(92.0, 102.0),
      child: InkWell(
        onTap: _addWindowFolder,
        borderRadius: BorderRadius.circular(data.sr(14)),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: data.sr(20),
                height: data.sr(20),
                decoration: const BoxDecoration(
                  color: Color(0xFFE5E7EB),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.add,
                  size: data.sr(14),
                  color: const Color(0xFF9CA3AF),
                ),
              ),
              SizedBox(height: data.sy(6)),
              Text(
                'Window ${_windowNames.length + 1}',
                style: TextStyle(
                  color: const Color(0xFF4A5565),
                  fontSize: data.sp(12).clamp(11.0, 12.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onWindowTabTap(int index) {
    setState(() => _selectedWindowIndex = index);
  }

  void _addWindowFolder() {
    setState(() {
      final nextIndex = _windowNames.length;
      _windowNames = List<String>.from(_windowNames)
        ..add('Window ${nextIndex + 1}');
      _windowEstimatesData = List<Map<String, dynamic>>.from(
        _windowEstimatesData,
      )..add(_emptyWindowEstimate());
      _selectedWindowIndex = nextIndex;
    });
  }

  Map<String, dynamic> _emptyWindowEstimate() {
    return {
      'window_name': '',
      'width': '0ft',
      'height': '0ft',
      'glazing_index': 0,
      'is_georgian_bar_enabled': true,
      'georgian_bar_design_index': null,
      'frame_width': '60mm',
      'frame_color_index': 0,
      'glass_type': 'Non Tampered',
      'glass_color_index': 0,
      'glass_thickness': '60mm',
    };
  }

  Widget _buildPreviewCard(ResponsivePageData data) {
    final previewAsset = widget.previewImageAsset ?? _fallbackPreviewAsset;
    final selectedWindowName = _windowNames[_selectedWindowIndex].trim().isEmpty
        ? 'Window Name'
        : _windowNames[_selectedWindowIndex].trim();
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5F3),
        borderRadius: BorderRadius.circular(data.sr(25)),
        border: Border.all(color: const Color(0xFF4C8F70)),
      ),
      padding: EdgeInsets.fromLTRB(
        data.sx(21),
        data.sy(20),
        data.sx(21),
        data.sy(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            selectedWindowName,
            style: TextStyle(
              color: const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(6)),
          Row(
            children: [
              Icon(
                Icons.info,
                size: data.sr(16),
                color: const Color(0xFF4C8F70),
              ),
              SizedBox(width: data.sx(8)),
              Text(
                'Your Design Preview',
                style: TextStyle(
                  color: const Color(0xFF4A5565),
                  fontSize: data.sp(16).clamp(14.0, 16.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(8)),
          Text(
            'You Choose ${widget.materialType} Type',
            style: TextStyle(
              color: const Color(0xFF4A5565),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(2)),
          Text(
            'This will be a design picture selected from\ninspiration gallery.',
            style: TextStyle(
              color: const Color(0xFF646464),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: data.sy(12)),
          ClipRRect(
            borderRadius: BorderRadius.circular(data.sr(12)),
            child: SizedBox(
              height: data.sy(105).clamp(92.0, 112.0),
              width: double.infinity,
              child: Image.asset(
                previewAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    Image.asset(_fallbackPreviewAsset, fit: BoxFit.cover),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEstimatedPriceCard(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGrGradient,
        borderRadius: BorderRadius.circular(data.sr(25)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 15,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        data.sx(21),
        data.sy(22),
        data.sx(21),
        data.sy(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Estimated Price',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(16).clamp(14.0, 16.0),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              AnimatedBuilder(
                animation: _estimatedBadgeController,
                builder: (context, _) {
                  final t = _estimatedBadgeController.value;
                  final start = Color.lerp(
                    AppColors.primaryGrStart,
                    AppColors.primaryGrEnd,
                    t,
                  )!;
                  final end = Color.lerp(
                    AppColors.primaryGrEnd,
                    AppColors.primaryGrStart,
                    t,
                  )!;
                  return Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: data.sx(12),
                      vertical: data.sy(4),
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [start, end],
                      ),
                      border: Border.all(color: Colors.white),
                      borderRadius: BorderRadius.circular(data.sr(8)),
                    ),
                    child: Text(
                      'Estimated',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(10).clamp(9.0, 10.0),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          SizedBox(height: data.sy(16)),
          _priceTile(data, name: 'Chawla', amount: 'PKR 145,000.00'),
          SizedBox(height: data.sy(10)),
          _priceTile(data, name: 'Prime', amount: 'PKR 139,000.00'),
          SizedBox(height: data.sy(10)),
          _priceTile(data, name: 'Alco', amount: 'PKR 135,000.00'),
          SizedBox(height: data.sy(16)),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.35)),
          SizedBox(height: data.sy(12)),
          _buildFinalSpecificationCard(data),
          SizedBox(height: data.sy(10)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(12),
              vertical: data.sy(8),
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(data.sr(12)),
            ),
            child: Text(
              '* Final price may vary based on material\nselection and installation complexity',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: data.sp(10).clamp(9.0, 10.0),
                fontWeight: FontWeight.w400,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _priceTile(
    ResponsivePageData data, {
    required String name,
    required String amount,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(14),
        vertical: data.sy(12),
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(data.sr(16)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                color: Colors.white,
                fontSize: data.sp(16).clamp(14.0, 16.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'APPROX',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(8).clamp(7.0, 8.0),
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                amount,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(14).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFinalSpecificationCard(ResponsivePageData data) {
    Widget infoRow(
      String leftTitle,
      String leftValue,
      String rightTitle,
      String rightValue,
    ) {
      return Row(
        children: [
          Expanded(
            child: _specItem(data, title: leftTitle, value: leftValue),
          ),
          SizedBox(width: data.sx(18)),
          Expanded(
            child: _specItem(data, title: rightTitle, value: rightValue),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(16),
        data.sy(14),
        data.sx(16),
        data.sy(14),
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(data.sr(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Final Specifications',
            style: TextStyle(
              color: Colors.white,
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: data.sy(12)),
          infoRow(
            'Dimensions',
            '1200 x 1500 mm',
            'Material',
            widget.materialType,
          ),
          SizedBox(height: data.sy(10)),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.45)),
          SizedBox(height: data.sy(10)),
          infoRow('Gauge', '0.9mm', 'Window Color', 'White'),
          SizedBox(height: data.sy(10)),
          infoRow('Glazing Type', 'Single', 'Panels', '2'),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            child: _showMoreSummaryDetails
                ? Column(
                    children: [
                      SizedBox(height: data.sy(10)),
                      infoRow('Number of windows', '2', 'Georgian Bar', 'No'),
                      SizedBox(height: data.sy(10)),
                      infoRow(
                        'Frame Width',
                        'Modern',
                        'Glass Type',
                        'Non Tampered',
                      ),
                      SizedBox(height: data.sy(10)),
                      infoRow(
                        'Frame Depth',
                        '65 mm',
                        'Opening Type',
                        'Sliding',
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
          SizedBox(height: data.sy(8)),
          Center(
            child: InkWell(
              borderRadius: BorderRadius.circular(data.sr(14)),
              onTap: () => setState(
                () => _showMoreSummaryDetails = !_showMoreSummaryDetails,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(8),
                  vertical: data.sy(4),
                ),
                child: AnimatedRotation(
                  turns: _showMoreSummaryDetails ? 0.5 : 0,
                  duration: const Duration(milliseconds: 220),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Colors.white.withValues(alpha: 0.95),
                    size: data.sr(18),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _specItem(
    ResponsivePageData data, {
    required String title,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontSize: data.sp(14).clamp(12.0, 14.0),
            fontWeight: FontWeight.w400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: data.sp(16).clamp(14.0, 16.0),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActions(ResponsivePageData data) {
    if (widget.managementMode) {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: data.sy(46).clamp(42.0, 46.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(data.sr(12)),
                border: Border.all(color: const Color(0xFFD7D7D7)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(data.sr(12)),
                onTap: _editEstimate,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: data.sr(18),
                      color: const Color(0xFF1F1F39),
                    ),
                    SizedBox(width: data.sx(10)),
                    Text(
                      'Edit Estimate',
                      style: TextStyle(
                        color: const Color(0xFF1F1F39),
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: data.sy(12)),
          SizedBox(
            width: double.infinity,
            height: data.sy(46).clamp(42.0, 46.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFDF1642),
                borderRadius: BorderRadius.circular(data.sr(12)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(data.sr(12)),
                onTap: _deleteEstimate,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: data.sr(18),
                      color: Colors.white,
                    ),
                    SizedBox(width: data.sx(10)),
                    Text(
                      'Delete Estimate',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            _smallOutlineIconButton(
              data,
              icon: Icons.save_alt_rounded,
              svgAsset: 'assets/images/Frame.svg',
              label: 'Save',
              onTap: _saveEstimate,
            ),
            SizedBox(width: data.sx(8)),
            Expanded(
              child: _outlineActionButton(
                data,
                icon: Icons.download_rounded,
                svgAsset: 'assets/images/material-symbols_download.svg',
                label: 'Download & Share',
                onTap: _downloadAndShare,
              ),
            ),
          ],
        ),
        SizedBox(height: data.sy(12)),
        SizedBox(
          width: double.infinity,
          height: data.sy(46).clamp(42.0, 46.0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppColors.primaryGrGradient,
              borderRadius: BorderRadius.circular(data.sr(12)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(data.sr(12)),
              onTap: _postInMarketplace,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    color: Colors.white,
                    size: data.sr(18),
                  ),
                  SizedBox(width: data.sx(10)),
                  Text(
                    'Post in Marketplace',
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
    );
  }

  Widget _outlineActionButton(
    ResponsivePageData data, {
    required IconData icon,
    String? svgAsset,
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: data.sy(46).clamp(42.0, 46.0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(data.sr(12)),
          border: Border.all(color: const Color(0xFF4C8F70)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(data.sr(12)),
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (svgAsset != null)
                SvgPicture.asset(
                  svgAsset,
                  width: data.sr(18),
                  height: data.sr(18),
                )
              else
                Icon(icon, color: const Color(0xFF4C8F70), size: data.sr(18)),
              SizedBox(width: data.sx(10)),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xFF4C8F70),
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _smallOutlineIconButton(
    ResponsivePageData data, {
    required IconData icon,
    String? svgAsset,
    required String label,
    required VoidCallback onTap,
  }) {
    final size = data.sy(46).clamp(42.0, 46.0);
    return SizedBox(
      width: data.sx(96).clamp(86.0, 102.0),
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(data.sr(12)),
          border: Border.all(color: const Color(0xFF4C8F70)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(data.sr(12)),
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (svgAsset != null)
                SvgPicture.asset(
                  svgAsset,
                  width: data.sr(16),
                  height: data.sr(16),
                )
              else
                Icon(icon, color: const Color(0xFF4C8F70), size: data.sr(16)),
              SizedBox(width: data.sx(6)),
              Text(
                label,
                style: TextStyle(
                  color: const Color(0xFF4C8F70),
                  fontSize: data.sp(13).clamp(11.0, 13.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveToFirebaseAndLocal({bool triggerGlow = true}) async {
    SavedEstimatesStore.instance.saveEstimate(
      designId: widget.designId,
      title: widget.title,
      triggerGlow: triggerGlow,
    );
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final docId = '${user.uid}_${widget.designId}';
        await FirebaseFirestore.instance
            .collection('saved_estimates')
            .doc(docId)
            .set({
          'userId': user.uid,
          'designId': widget.designId,
          'title': widget.title,
          'type': 'Windows',
          'materialType': widget.materialType,
          'windowEstimates': _windowEstimatesData,
          'updatedAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        await FirebaseFirestore.instance.collection('notifications').add({
          'targetUserId': user.uid,
          'title': 'Estimate Saved',
          'message':
              'Your estimate "${widget.title}" has been saved to My Estimates.',
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
          'type': 'success',
        });
      } catch (e) {
        debugPrint('Firebase save error: $e');
      }
    }
  }

  Future<void> _saveEstimate() async {
    await _saveToFirebaseAndLocal();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Estimate saved successfully.')),
    );
  }

  Future<void> _downloadAndShare() async {
    await _saveToFirebaseAndLocal();

    final doc = pw.Document();
    final fmt = NumberFormat('#,##0.00');

    doc.addPage(
      pw.Page(
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Estimate: ${widget.title}',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Material: ${widget.materialType}',
                style: const pw.TextStyle(fontSize: 14),
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'Windows (${_windowNames.length})',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              for (int i = 0; i < _windowNames.length; i++) ...[
                pw.Text(
                  _windowNames[i],
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                if (i < _windowEstimatesData.length) ...[
                  pw.Text(
                    'Size: ${_windowEstimatesData[i]['widthText'] ?? '-'} x ${_windowEstimatesData[i]['heightText'] ?? '-'}',
                  ),
                  if (_windowEstimatesData[i]['total'] != null)
                    pw.Text(
                      'Price: PKR ${fmt.format(_windowEstimatesData[i]['total'])}',
                    ),
                ],
                pw.SizedBox(height: 6),
              ],
            ],
          );
        },
      ),
    );

    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: '${widget.title.replaceAll(' ', '_')}_estimate.pdf',
    );
  }

  Future<void> _postInMarketplace() async {
    await _saveToFirebaseAndLocal(triggerGlow: false);

    SavedProjectsStore.instance.saveProject(
      designId: widget.designId,
      title: widget.title,
    );

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await FirebaseFirestore.instance.collection('notifications').add({
          'targetUserId': user.uid,
          'title': 'Project Posted',
          'message':
              'Your project "${widget.title}" is now live in the Marketplace. Fabricators can bid for 7 days.',
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
          'type': 'info',
        });
      } catch (e) {
        debugPrint('Firebase notification error: $e');
      }
    }

    try {
      await MarketplaceBidService().postBidProject(
        scope: 'windows',
        projectTitle: widget.title,
        designId: widget.designId,
        estimatedAmountByApp: 85000,
        estimatePayload: {
          'materialType': widget.materialType,
          'windowNames': _windowNames,
          'windowEstimates': _windowEstimatesData,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Posted in marketplace.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to post: $e')),
      );
    }
  }

  void _editEstimate() {
    Navigator.of(context).pushNamed(
      AppRouter.homeOwnerWindowEstimateDetails,
      arguments: {
        'windowCount': _windowNames.length,
        'windowEstimates': _windowEstimatesData.isEmpty
            ? List.generate(_windowNames.length, (_) => _emptyWindowEstimate())
            : _windowEstimatesData,
        'selectedWindowIndex': _selectedWindowIndex,
      },
    );
  }

  void _deleteEstimate() {
    final deleted = SavedEstimatesStore.instance.deleteEstimateByDesignId(
      widget.designId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted ? 'Estimate deleted.' : 'Estimate not found in saved list.',
        ),
      ),
    );
    Navigator.of(context).pop();
  }
}
