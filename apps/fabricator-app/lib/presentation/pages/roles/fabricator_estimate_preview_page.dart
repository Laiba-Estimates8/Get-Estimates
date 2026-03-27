import 'package:app/app/router/app_router.dart';
import 'package:app/core/fabricator/saved_estimates_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class FabricatorEstimatePreviewPage extends StatefulWidget {
  const FabricatorEstimatePreviewPage({
    super.key,
    required this.designId,
    required this.title,
    this.previewImageAsset,
    this.dateText,
  });

  final String designId;
  final String title;
  final String? previewImageAsset;
  final String? dateText;

  @override
  State<FabricatorEstimatePreviewPage> createState() =>
      _FabricatorEstimatePreviewPageState();
}

class _FabricatorEstimatePreviewPageState
    extends State<FabricatorEstimatePreviewPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _fallbackPreviewAsset =
      'assets/images/window_estimate_preview.png';

  int _selectedWindowIndex = 0;
  List<String> _windowNames = const ['Window 1', 'Window 2', 'Window 3'];
  List<Map<String, dynamic>> _windowEstimatesData = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final previewAsset = widget.previewImageAsset ?? _fallbackPreviewAsset;
    precacheImage(AssetImage(previewAsset), context);
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        final footerHeight = data.sy(64).clamp(58.0, 68.0);
        return Stack(
          children: [
            _buildHeroBackground(data),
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
                  SizedBox(height: data.sy(99)),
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
              child: FabricatorBottomNav(
                data: data,
                activeTab: FabricatorNavTab.estimates,
                includeBottomInset: false,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeroBackground(ResponsivePageData data) {
    final heroImageHeight = data.sy(286).clamp(252.0, 298.0);
    final bottomFadeHeight = data.sy(112).clamp(96.0, 118.0);
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFFF0F5F3))),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: heroImageHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/fabricator_header_bg.png',
                fit: BoxFit.cover,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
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
          left: 0,
          right: 0,
          top: heroImageHeight - bottomFadeHeight,
          height: bottomFadeHeight,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00F0F5F3), Color(0xFFF0F5F3)],
                stops: [0.0, 0.55],
              ),
            ),
          ),
        ),
      ],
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
    return SizedBox(
      width: data.sx(95.33).clamp(92.0, 102.0),
      child: InkWell(
        onTap: () => setState(() => _selectedWindowIndex = index),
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
                _windowNames[index],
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
        onTap: () {
          setState(() {
            final next = _windowNames.length + 1;
            _windowNames = List<String>.from(_windowNames)..add('Window $next');
            _windowEstimatesData = List<Map<String, dynamic>>.from(
              _windowEstimatesData,
            )..add(_emptyWindowEstimate());
            _selectedWindowIndex = next - 1;
          });
        },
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

  Widget _buildPreviewCard(ResponsivePageData data) {
    final previewAsset = widget.previewImageAsset ?? _fallbackPreviewAsset;
    final selectedWindowName = _windowNames[_selectedWindowIndex];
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
            'You Choose UPVC Type',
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
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(12),
                  vertical: data.sy(4),
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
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
              ),
            ],
          ),
          SizedBox(height: data.sy(16)),
          _priceRow(data, 'Base Installation Fee', 'PKR. 50.00'),
          SizedBox(height: data.sy(8)),
          _priceRow(data, 'Price per sq. inches', 'PKR. 15.00'),
          SizedBox(height: data.sy(8)),
          _priceRow(data, 'Area (0 x 0)', '0.00 sq. inches'),
          SizedBox(height: data.sy(12)),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.35)),
          SizedBox(height: data.sy(10)),
          Row(
            children: [
              Text(
                'Total',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(18).clamp(16.0, 18.0),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                'PKR. 0.00',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(24).clamp(20.0, 24.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _priceRow(ResponsivePageData data, String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: const Color(0xCCFFFFFF),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: data.sp(14).clamp(13.0, 14.0),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActions(ResponsivePageData data) {
    return Column(
      children: [
        _outlinedButton(
          data,
          icon: Icons.edit_outlined,
          label: 'Edit Estimate',
          labelColor: const Color(0xFF1F1F39),
          onTap: _onEditEstimate,
        ),
        SizedBox(height: data.sy(12)),
        _filledButton(
          data,
          icon: Icons.delete_outline_rounded,
          label: 'Delete Estimate',
          color: const Color(0xFFDF1642),
          onTap: _onDeleteEstimate,
        ),
      ],
    );
  }

  Widget _outlinedButton(
    ResponsivePageData data, {
    required IconData icon,
    required String label,
    required Color labelColor,
    required VoidCallback onTap,
  }) {
    return SizedBox(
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
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: data.sr(18), color: labelColor),
              SizedBox(width: data.sx(10)),
              Text(
                label,
                style: TextStyle(
                  color: labelColor,
                  fontSize: data.sp(14).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filledButton(
    ResponsivePageData data, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: data.sy(46).clamp(42.0, 46.0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(data.sr(12)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(data.sr(12)),
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: data.sr(18), color: Colors.white),
              SizedBox(width: data.sx(10)),
              Text(
                label,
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
    );
  }

  void _onEditEstimate() {
    Navigator.of(context).pushNamed(
      AppRouter.fabricatorWindowEstimateDetails,
      arguments: {
        'windowCount': _windowNames.length,
        'windowEstimates': _windowEstimatesData.isEmpty
            ? List.generate(_windowNames.length, (_) => _emptyWindowEstimate())
            : _windowEstimatesData,
        'selectedWindowIndex': _selectedWindowIndex,
      },
    );
  }

  void _onDeleteEstimate() {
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
      'glass_type': 'Tempered',
      'glass_color_index': 0,
      'glass_thickness': '60mm',
    };
  }
}
