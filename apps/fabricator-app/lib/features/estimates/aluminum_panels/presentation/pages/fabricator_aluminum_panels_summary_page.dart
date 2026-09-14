import 'package:app/core/di/injector.dart';
import 'package:app/features/estimates/shared/presentation/support/estimate_action_feedback.dart';
import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/presentation/cubit/estimate_action_cubit.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_estimates_pricing/get_estimates_pricing.dart';
import '../../../shared/presentation/cubit/product_pricing_cubit.dart';
import 'package:app/features/estimates/shared/application/usecases/share_estimate_usecase.dart';

class FabricatorAluminumPanelsSummaryPage extends StatefulWidget {
  const FabricatorAluminumPanelsSummaryPage({
    super.key,
    required this.designId,
    required this.title,
    this.previewImageAsset,
    this.flowLabel = 'Aluminum Panels',
    this.lengthText = '0',
    this.heightText = '0',
    this.folderIconId = EstimateFolderIcons.defaultId,
    this.productId,
    this.panelCount = 1,
  });

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final String designId;
  final String title;
  final String? previewImageAsset;
  final String flowLabel;
  final String lengthText;
  final String heightText;
  final String folderIconId;
  final String? productId;
  final int panelCount;

  @override
  State<FabricatorAluminumPanelsSummaryPage> createState() =>
      _FabricatorAluminumPanelsSummaryPageState();
}

class _FabricatorAluminumPanelsSummaryPageState
    extends State<FabricatorAluminumPanelsSummaryPage> {
  static const _fallbackPreviewImageAsset =
      'assets/images/placeholder_image.png';
  final ProductPricingCubit _pricing = getIt<ProductPricingCubit>();

  double get _area =>
      WardrobePanelProductEstimate.areaSqFt(
        widthFt: _parseDimension(widget.lengthText),
        heightFt: _parseDimension(widget.heightText),
      ) *
      widget.panelCount;
  double get _total => _area * (_pricing.state ?? 0);

  @override
  void initState() {
    super.initState();
    _pricing.load(widget.productId ?? '');
  }

  @override
  void dispose() {
    _pricing.close();
    super.dispose();
  }

  bool _validatePricing() {
    if (_pricing.state != null && _area.isFinite && _area > 0) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Product pricing or valid dimensions are unavailable. Please try again.',
        ),
      ),
    );
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: FabricatorAluminumPanelsSummaryPage._designWidth,
      designHeight: FabricatorAluminumPanelsSummaryPage._designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        return FabricatorStackedRouteWithBottomChrome(
          backdrop: const Color(0xFFF0F5F3),
          main: SingleChildScrollView(
            padding:
                EdgeInsets.fromLTRB(data.sx(16), data.sy(59), data.sx(16), 0)
                    .add(
                      FabricatorStackedNavLayout.scrollBottomOnly(
                        context,
                        data,
                      ),
                    )
                    .add(EdgeInsets.only(bottom: data.sy(20))),
            child: Column(
              children: [
                _buildTopBar(data),
                SizedBox(height: data.sy(24)),
                _buildDesignPreviewCard(data),
                SizedBox(height: data.sy(18)),
                BlocBuilder<ProductPricingCubit, double?>(
                  bloc: _pricing,
                  builder: (context, rate) =>
                      _buildPriceCard(data, _area, _total),
                ),
                SizedBox(height: data.sy(16)),
                _buildBottomActions(data),
              ],
            ),
          ),
          bottom: FabricatorBottomNav(
            data: data,
            activeTab: FabricatorNavTab.home,
            useViewPaddingBottomInset: true,
            disableActiveState: true,
          ),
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
            onTap: () => context.pop(),
            borderRadius: BorderRadius.circular(data.sr(10)),
            child: Container(
              width: data.sr(27).clamp(24.0, 27.0),
              height: data.sr(27).clamp(24.0, 27.0),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF090909)),
                borderRadius: BorderRadius.circular(data.sr(10)),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: data.sr(13).clamp(11.0, 13.0),
                color: const Color(0xFF090909),
              ),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                'Aluminum Panels',
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: const Color(0xFF090909),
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
            'You Choose ${widget.flowLabel}',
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
              child: (widget.previewImageAsset ?? '').startsWith('https://')
                  ? Image.network(widget.previewImageAsset!, fit: BoxFit.cover)
                  : Image.asset(
                      widget.previewImageAsset ?? _fallbackPreviewImageAsset,
                      fit: BoxFit.cover,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceCard(ResponsivePageData data, double area, double total) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(21),
        data.sy(28),
        data.sx(21),
        data.sy(18),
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
                _priceRow(data, 'Base Installation Fee', 'PKR. 0.00'),
                SizedBox(height: data.sy(8)),
                _priceRow(
                  data,
                  'Price per sq. ft',
                  _pricing.state == null
                      ? '-'
                      : 'PKR. ${_pricing.state!.toStringAsFixed(2)}',
                ),
                SizedBox(height: data.sy(8)),
                _priceRow(
                  data,
                  'Area (${widget.lengthText} x ${widget.heightText})',
                  '${area.toStringAsFixed(2)} sq. ft',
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
                _pricing.state == null
                    ? '-'
                    : 'PKR. ${total.toStringAsFixed(2)}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(40).clamp(26.0, 40.0),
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
                onTap: _shareEstimate,
              ),
            ),
          ],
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
    return FeetInchesConverter.parseFeet(raw);
  }

  Future<void> _shareEstimate() async {
    if (!_validatePricing()) return;
    try {
      await getIt<ShareEstimateUseCase>()(
        title: widget.title,
        rows: {
          'Type': widget.flowLabel,
          'Dimensions': '${widget.lengthText} x ${widget.heightText}',
          'Quantity': '${widget.panelCount}',
          'Area': '${_area.toStringAsFixed(2)} sq ft',
          'Rate per sq ft': 'PKR ${_pricing.state!.toStringAsFixed(2)}',
          'Total': 'PKR ${_total.toStringAsFixed(2)}',
        },
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to share estimate. Please try again.'),
        ),
      );
    }
  }

  Future<void> _saveEstimate() async {
    if (!_validatePricing()) return;
    final saved = await getIt<EstimateActionCubit>().saveEstimate(
      EstimateDraft(
        designId: widget.designId,
        title: widget.title,
        folderIconId: widget.folderIconId,
        flowLabel: widget.flowLabel,
        productId: widget.productId,
        materialPricePerSqft: _pricing.state,
        quantity: widget.panelCount,
        lengthText: widget.lengthText,
        heightText: widget.heightText,
        previewImageAsset: widget.previewImageAsset?.trim().isNotEmpty == true
            ? widget.previewImageAsset!.trim()
            : null,
      ),
      total: _total,
    );
    if (!saved && mounted) {
      showEstimateActionFailure(context, getIt<EstimateActionCubit>().state);
    }
  }


}
