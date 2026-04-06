import 'package:app/core/home_owner/saved_estimates_store.dart';
import 'package:app/core/home_owner/saved_projects_store.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:app/data/services/marketplace_bid_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerSafetyGrillsEstimatePage extends StatefulWidget {
  const HomeOwnerSafetyGrillsEstimatePage({
    super.key,
    this.estimateName = 'Safety Grills',
    this.lengthText = '0',
    this.heightText = '0',
    this.previewImageAsset,
    this.flowLabel,
    this.materialPricePerSqft,
  });

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final String estimateName;
  final String lengthText;
  final String heightText;
  final String? previewImageAsset;
  final String? flowLabel;

  /// From admin product upload (PKR / sq. ft.); estimate uses this instead of
  /// the default area rate when the user picked a gallery design with a price.
  final double? materialPricePerSqft;

  @override
  State<HomeOwnerSafetyGrillsEstimatePage> createState() =>
      _HomeOwnerSafetyGrillsEstimatePageState();
}

class _HomeOwnerSafetyGrillsEstimatePageState
    extends State<HomeOwnerSafetyGrillsEstimatePage> {
  static const _fallbackPreviewImageAsset = 'assets/images/frame_12.png';
  static const _baseFee = 50.0;
  static const _defaultPricePerSqft = 15.0;

  @override
  Widget build(BuildContext context) {
    final length = _parseDimension(widget.lengthText);
    final height = _parseDimension(widget.heightText);
    final areaSqft = length * height;
    final ratePerSqft =
        widget.materialPricePerSqft ?? _defaultPricePerSqft;
    final useGalleryMaterialRate = widget.materialPricePerSqft != null;
    final total = _baseFee + (areaSqft * ratePerSqft);

    return ResponsivePage(
      designWidth: HomeOwnerSafetyGrillsEstimatePage._designWidth,
      designHeight: HomeOwnerSafetyGrillsEstimatePage._designHeight,
      backgroundColor: const Color(0xFFF5F5F5),
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        return Stack(
          children: [
            Positioned.fill(child: _buildHeroBackground(data)),
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                data.sx(16),
                data.sy(59),
                data.sx(16),
                bottomNavHeight + data.sy(20),
              ),
              child: Column(
                children: [
                  _buildTopBar(data),
                  SizedBox(height: data.sy(98)),
                  _buildDesignPreviewCard(data),
                  SizedBox(height: data.sy(18)),
                  _buildPriceCard(
                    data,
                    areaSqft: areaSqft,
                    total: total,
                    ratePerSqft: ratePerSqft,
                    useGalleryMaterialRate: useGalleryMaterialRate,
                  ),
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
                activeTab: HomeOwnerNavTab.home,
                includeBottomInset: false,
                disableActiveState: true,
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
        const Positioned.fill(child: ColoredBox(color: Color(0xFFF5F5F5))),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: heroImageHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/home_owner_header_bg.png',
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
                colors: [Color(0x00F5F5F5), Color(0xFFF5F5F5)],
                stops: [0.0, 0.55],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar(ResponsivePageData data) {
    final flowLabel = widget.flowLabel ?? 'Safety Grills';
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
          SizedBox(width: data.sx(12)),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '$flowLabel Estimate',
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
        ],
      ),
    );
  }

  Widget _buildDesignPreviewCard(ResponsivePageData data) {
    final flowLabel = widget.flowLabel ?? 'Safety Grills';
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(21),
        data.sy(20),
        data.sx(21),
        data.sy(20),
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5F3),
        borderRadius: BorderRadius.circular(data.sr(25)),
        border: Border.all(color: const Color(0xFF4C8F70)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_rounded,
                size: data.sr(16),
                color: const Color(0xFF4A5565),
              ),
              SizedBox(width: data.sx(10)),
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
          SizedBox(height: data.sy(12)),
          Text(
            'You Choose $flowLabel',
            style: TextStyle(
              color: const Color(0xFF4A5565),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(4)),
          Text(
            'This will be a design picture selected from inspiration gallery.',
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
              width: double.infinity,
              height: data.sy(105).clamp(96.0, 110.0),
              child: Image.asset(
                widget.previewImageAsset ?? _fallbackPreviewImageAsset,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceCard(
    ResponsivePageData data, {
    required double areaSqft,
    required double total,
    required double ratePerSqft,
    required bool useGalleryMaterialRate,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(21),
        data.sy(28),
        data.sx(21),
        data.sy(28),
      ),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGrGradient,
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
                  color: const Color(0x33FFFFFF),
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
          SizedBox(height: data.sy(12)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(data.sx(16)),
            decoration: BoxDecoration(
              color: const Color(0x1AFFFFFF),
              borderRadius: BorderRadius.circular(data.sr(16)),
            ),
            child: Column(
              children: [
                _priceRow(data, 'Base Installation Fee', 'PKR. 50.00'),
                SizedBox(height: data.sy(8)),
                _priceRow(
                  data,
                  useGalleryMaterialRate
                      ? 'Design rate (per sq. ft.)'
                      : 'Standard rate (per sq. ft.)',
                  'PKR. ${ratePerSqft.toStringAsFixed(2)}',
                ),
                SizedBox(height: data.sy(8)),
                _priceRow(
                  data,
                  'Area (${widget.lengthText} × ${widget.heightText})',
                  '${areaSqft.toStringAsFixed(2)} sq. ft.',
                ),
              ],
            ),
          ),
          SizedBox(height: data.sy(14)),
          const Divider(color: Color(0x4DFFFFFF), height: 1),
          SizedBox(height: data.sy(14)),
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
                'PKR. ${total.toStringAsFixed(2)}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(24).clamp(20.0, 24.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(12)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(12),
              vertical: data.sy(8),
            ),
            decoration: BoxDecoration(
              color: const Color(0x1AFFFFFF),
              borderRadius: BorderRadius.circular(data.sr(12)),
            ),
            child: Text(
              '* Final price may vary based on material selection and installation complexity',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xB3FFFFFF),
                fontSize: data.sp(10).clamp(9.0, 10.0),
                fontWeight: FontWeight.w400,
              ),
            ),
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
                onTap: () {},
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

  double _parseDimension(String raw) {
    final normalized = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(normalized) ?? 0;
  }

  void _saveEstimate() {
    final flowLabel = widget.flowLabel ?? 'Safety Grills';
    final normalizedFlow = flowLabel.toLowerCase().replaceAll(' ', '-');
    final title = widget.estimateName.trim().isEmpty
        ? flowLabel
        : widget.estimateName.trim();
    SavedEstimatesStore.instance.saveEstimate(
      designId: '$normalizedFlow-estimate',
      title: title,
    );
  }

  Future<void> _postInMarketplace() async {
    final flowLabel = widget.flowLabel ?? 'Safety Grills';
    final normalizedFlow = flowLabel.toLowerCase().replaceAll(' ', '-');
    final title = widget.estimateName.trim().isEmpty
        ? flowLabel
        : widget.estimateName.trim();
    final length = _parseDimension(widget.lengthText);
    final height = _parseDimension(widget.heightText);
    final areaSqft = length * height;
    final ratePerSqft =
        widget.materialPricePerSqft ?? _defaultPricePerSqft;
    final total = _baseFee + (areaSqft * ratePerSqft);

    SavedEstimatesStore.instance.saveEstimate(
      designId: '$normalizedFlow-estimate',
      title: title,
      triggerGlow: false,
    );
    SavedProjectsStore.instance.saveProject(
      designId: '$normalizedFlow-estimate',
      title: title,
    );

    try {
      await MarketplaceBidService().postBidProject(
        scope: 'safety_grills',
        projectTitle: title,
        designId: '$normalizedFlow-estimate',
        estimatedAmountByApp: total.round(),
        estimatePayload: {
          'flowLabel': flowLabel,
          'lengthText': widget.lengthText,
          'heightText': widget.heightText,
          if (widget.materialPricePerSqft != null)
            'usedGalleryMaterialRate': true,
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Posted in marketplace.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to post: $e')));
    }
  }
}
