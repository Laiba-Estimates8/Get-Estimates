import 'package:go_router/go_router.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_route_payloads.dart';
import 'package:app/features/estimates/shared/domain/entities/window_estimate_draft.dart';
import 'package:app/features/estimates/shared/presentation/cubit/estimate_action_cubit.dart';
import 'package:app/features/estimates/shared/presentation/cubit/saved_estimates_cubit.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/shared/widgets/app_success_feedback.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:get_estimates_pricing/get_estimates_pricing.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';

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
  final SavedEstimatesCubit _savedEstimatesCubit = getIt<SavedEstimatesCubit>();
  final EstimateActionCubit _estimateActionCubit = getIt<EstimateActionCubit>();

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _fallbackPreviewAsset =
      'assets/images/window_estimate_preview.png';

  int _selectedWindowIndex = 0;
  List<String> _windowNames = const ['Window 1'];
  List<WindowEstimateDraft> _windowEstimatesData = const [];

  SavedEstimate? get _estimate =>
      _savedEstimatesCubit.state.findByDesignId(widget.designId);

  double get _area {
    final estimate = _estimate;
    if (estimate == null) return 0;
    if (estimate.windowEstimates.isNotEmpty) {
      return estimate.windowEstimates.fold(
        0,
        (sum, row) => sum + WindowEstimateMaterialPricing.areaSqFt(row),
      );
    }
    return WardrobePanelProductEstimate.areaSqFt(
          widthFt: FeetInchesConverter.parseFeet(estimate.lengthText ?? ''),
          heightFt: FeetInchesConverter.parseFeet(estimate.heightText ?? ''),
        ) *
        estimate.quantity;
  }

  double? get _total {
    final snapshot = _estimate?.totalPkr;
    if (snapshot != null && snapshot.isFinite && snapshot >= 0) return snapshot;
    final rate = _estimate?.materialPricePerSqft;
    return rate != null && rate.isFinite && rate > 0 && _area > 0
        ? _area * rate
        : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final savedEstimate = _savedEstimatesCubit.state.findByDesignId(
      widget.designId,
    );
    final previewAsset =
        widget.previewImageAsset ??
        savedEstimate?.previewImageAsset ??
        _fallbackPreviewAsset;
    if (!previewAsset.startsWith('http')) {
      precacheImage(AssetImage(previewAsset), context);
    }
    if (_windowEstimatesData.isEmpty && savedEstimate != null) {
      if (savedEstimate.windowEstimates.isEmpty) {
        _windowNames = [savedEstimate.title];
      }
      _windowEstimatesData = savedEstimate.windowEstimates
          .map(WindowEstimateDraft.fromJson)
          .toList();
      if (_windowEstimatesData.isNotEmpty) {
        _windowNames = List<String>.generate(
          _windowEstimatesData.length,
          (index) => _windowEstimatesData[index].displayLabel(index),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: AppColors.pageBackground(context),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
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

  Widget _buildTopBar(ResponsivePageData data) {
    final headingColor = AppColors.textFor(context);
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
                color: AppColors.surfaceFor(context),
                border: Border.all(color: AppColors.borderFor(context)),
                borderRadius: BorderRadius.circular(data.sr(10)),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: data.sr(13).clamp(11.0, 13.0),
                color: headingColor,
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
                    color: headingColor,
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
    final isDark = AppColors.isDark(context);
    return SizedBox(
      width: data.sx(95.33).clamp(92.0, 102.0),
      child: InkWell(
        onTap: () => setState(() => _selectedWindowIndex = index),
        borderRadius: BorderRadius.circular(data.sr(14)),
        child: Container(
          decoration: BoxDecoration(
            gradient: selected ? AppColors.primaryGrGradient : null,
            color: selected
                ? null
                : (isDark
                      ? AppColors.darkSurfaceElevated
                      : Colors.white.withValues(alpha: 0.72)),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : AppColors.borderFor(context),
            ),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? const Color(0x14000000)
                    : const Color(0x12000000),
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
                  color: selected ? Colors.white : AppColors.textFor(context),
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
    final isDark = AppColors.isDark(context);
    return SizedBox(
      width: data.sx(95.33).clamp(92.0, 102.0),
      child: InkWell(
        onTap: () {
          setState(() {
            final next = _windowNames.length + 1;
            _windowNames = List<String>.from(_windowNames)..add('Window $next');
            _windowEstimatesData = List<WindowEstimateDraft>.from(
              _windowEstimatesData,
            )..add(WindowEstimateDraft.defaults());
            _selectedWindowIndex = next - 1;
          });
        },
        borderRadius: BorderRadius.circular(data.sr(14)),
        child: Container(
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurfaceElevated
                : Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(color: AppColors.borderFor(context)),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? const Color(0x14000000)
                    : const Color(0x12000000),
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
                  color: AppColors.textFor(context),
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
    final savedEstimate = _savedEstimatesCubit.state.findByDesignId(
      widget.designId,
    );
    final previewAsset =
        widget.previewImageAsset ??
        savedEstimate?.previewImageAsset ??
        _fallbackPreviewAsset;
    final selectedWindowName = _windowNames[_selectedWindowIndex];
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.elevatedSurfaceFor(context),
        borderRadius: BorderRadius.circular(data.sr(25)),
        border: Border.all(color: AppColors.borderFor(context)),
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
              color: AppColors.textFor(context),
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
                  color: AppColors.textFor(context),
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
              color: AppColors.textFor(context),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: data.sy(2)),
          Text(
            'This will be a design picture selected from\ninspiration gallery.',
            style: TextStyle(
              color: AppColors.mutedFor(context),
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
              child: previewAsset.startsWith('http')
                  ? Image.network(
                      previewAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Image.asset(_fallbackPreviewAsset, fit: BoxFit.cover),
                    )
                  : Image.asset(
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
          _priceRow(data, 'Type', _estimate?.flowLabel ?? '-'),
          SizedBox(height: data.sy(8)),
          _priceRow(
            data,
            'Price per sq. ft',
            _estimate?.materialPricePerSqft == null
                ? '-'
                : 'PKR. ${_estimate!.materialPricePerSqft!.toStringAsFixed(2)}',
          ),
          SizedBox(height: data.sy(8)),
          _priceRow(data, 'Area', '${_area.toStringAsFixed(2)} sq. ft'),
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
                _total == null ? '-' : 'PKR. ${_total!.toStringAsFixed(2)}',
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
          labelColor: AppColors.textFor(context),
          onTap: _onEditEstimate,
        ),
        SizedBox(height: data.sy(12)),
        _filledButton(
          data,
          icon: Icons.delete_outline_rounded,
          label: 'Delete Estimate',
          color: const Color(0xFFDF1642),
          onTap: () => _onDeleteEstimate(),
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
          color: AppColors.surfaceFor(context),
          borderRadius: BorderRadius.circular(data.sr(12)),
          border: Border.all(color: AppColors.borderFor(context)),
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
    final estimate = _estimate;
    if (estimate == null) return;
    if (estimate.windowEstimates.isEmpty) {
      final flow = (estimate.flowLabel ?? '').toLowerCase();
      final panels = flow.contains('panel');
      context.pushNamed(
        panels
            ? AppRouter.fabricatorAluminumPanels
            : AppRouter.fabricatorSafetyGrillsDimensions,
        extra: {
          'designId': estimate.designId,
          'estimateName': estimate.title,
          'length': estimate.lengthText,
          'height': estimate.heightText,
          'flowKind': panels
              ? 'aluminumPanel'
              : flow.contains('gate')
              ? 'mainGate'
              : 'safetyGrills',
          'flowLabel': estimate.flowLabel,
          'pillarOption': estimate.pillarOption,
          'productId': estimate.productId,
          'materialPricePerSqft': estimate.materialPricePerSqft,
          'previewImageAsset': estimate.previewImageAsset,
          'folderIconId': estimate.folderIconId,
          'panelCount': estimate.quantity,
        },
      );
      return;
    }
    context.pushNamed(
      AppRouter.fabricatorWindowEstimateDetails,
      extra: WindowEstimateDetailsRoutePayload(
        windowDrafts: _windowEstimatesData.isEmpty
            ? List<WindowEstimateDraft>.generate(
                _windowNames.length,
                (_) => WindowEstimateDraft.defaults(),
              )
            : _windowEstimatesData,
        selectedWindowIndex: _selectedWindowIndex,
        materialType: estimate.flowLabel ?? 'Aluminum',
        folderIconId: estimate.folderIconId,
      ),
    );
  }

  Future<void> _onDeleteEstimate() async {
    final deleted = await _estimateActionCubit.deleteEstimateByDesignId(
      widget.designId,
      notFoundMessage: 'Estimate not found in saved list.',
    );
    if (!mounted) return;
    if (deleted) {
      await AppSuccessFeedback.show(context, 'Estimate deleted.');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Estimate not found in saved list.')),
      );
    }
    if (!mounted) return;
    context.pop();
  }
}
