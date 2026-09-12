import 'package:go_router/go_router.dart';
import 'package:app/features/estimates/shared/application/usecases/share_estimate_usecase.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/features/estimates/shared/presentation/support/estimate_action_feedback.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_route_payloads.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/window_estimate_draft.dart';
import 'package:app/features/estimates/shared/presentation/cubit/estimate_action_cubit.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/shared/widgets/app_success_feedback.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:get_estimates_pricing/get_estimates_pricing.dart';
import 'package:app/features/estimates/windows/presentation/cubit/window_pricing_cubit.dart';

class FabricatorWindowEstimateSummaryPage extends StatefulWidget {
  const FabricatorWindowEstimateSummaryPage({
    super.key,
    required this.designId,
    required this.title,
    this.windowEstimates,
    this.previewImageAsset,
    this.materialType = 'UPVC',
    this.managementMode = false,
    this.folderIconId = EstimateFolderIcons.defaultId,
  });

  final String designId;
  final String title;
  final List<dynamic>? windowEstimates;
  final String? previewImageAsset;
  final String materialType;
  final bool managementMode;
  final String folderIconId;

  @override
  State<FabricatorWindowEstimateSummaryPage> createState() =>
      _FabricatorWindowEstimateSummaryPageState();
}

class _FabricatorWindowEstimateSummaryPageState
    extends State<FabricatorWindowEstimateSummaryPage>
    with SingleTickerProviderStateMixin {
  final EstimateActionCubit _estimateActionCubit = getIt<EstimateActionCubit>();
  final WindowPricingCubit _pricingCubit = getIt<WindowPricingCubit>();

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static const _fallbackPreviewAsset =
      'assets/images/window_estimate_preview.png';

  int _selectedWindowIndex = 0;
  bool _didInit = false;
  bool _showMoreSummaryDetails = false;
  List<String> _windowNames = const ['Window 1'];
  List<WindowEstimateDraft> _windowEstimatesData = const [];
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
        final storedEstimates = <WindowEstimateDraft>[];
        final labels = <String>[];
        for (int i = 0; i < estimates.length; i++) {
          final entry = estimates[i];
          if (entry is Map<String, dynamic>) {
            final draft = WindowEstimateDraft.fromJson(entry);
            storedEstimates.add(draft);
            labels.add(draft.displayLabel(i));
          }
        }
        if (labels.isNotEmpty) {
          _windowNames = labels;
          _windowEstimatesData = storedEstimates;
        }
      }
      if (_windowEstimatesData.length < _windowNames.length) {
        final synced = List<WindowEstimateDraft>.from(_windowEstimatesData);
        while (synced.length < _windowNames.length) {
          synced.add(WindowEstimateDraft.defaults());
        }
        _windowEstimatesData = synced;
      }
      _pricingCubit.load(
        widget.materialType,
        _windowEstimatesData.map((draft) => draft.toJson()).toList(),
      );
    }
    final previewAsset = widget.previewImageAsset ?? _fallbackPreviewAsset;
    precacheImage(AssetImage(previewAsset), context);
  }

  @override
  void dispose() {
    _estimatedBadgeController.dispose();
    _pricingCubit.close();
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
                  BlocBuilder<WindowPricingCubit, WindowPricingState>(
                    bloc: _pricingCubit,
                    builder: (context, state) => _buildEstimatedPriceCard(data),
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
              child: FabricatorBottomNav(
                data: data,
                activeTab: widget.managementMode
                    ? FabricatorNavTab.estimates
                    : FabricatorNavTab.home,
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
                    color: const Color(0xFF090909),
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
      _windowEstimatesData = List<WindowEstimateDraft>.from(
        _windowEstimatesData,
      )..add(WindowEstimateDraft.defaults());
      _selectedWindowIndex = nextIndex;
    });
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
          _pricedTile(data, 0),
          SizedBox(height: data.sy(10)),
          _pricedTile(data, 1),
          SizedBox(height: data.sy(10)),
          _pricedTile(data, 2),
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

  Widget _pricedTile(ResponsivePageData data, int index) {
    final rows = _pricingCubit.state.rows;
    final fallback = widget.materialType == 'Aluminum'
        ? const ['Chawla', 'Prime', 'Alco']
        : const ['Belgium', 'German', 'Turkey'];
    return _priceTile(
      data,
      name: index < rows.length ? rows[index].label : fallback[index],
      amount: index < rows.length
          ? NumberFormat.currency(
              locale: 'en_PK',
              symbol: 'PKR ',
              decimalDigits: 2,
            ).format(rows[index].total)
          : '-',
    );
  }

  Map<String, dynamic> get _selectedSpecification =>
      _windowEstimatesData.isEmpty
      ? const {}
      : _windowEstimatesData[_selectedWindowIndex.clamp(
              0,
              _windowEstimatesData.length - 1,
            )]
            .toJson();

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
            WindowEstimateMaterialPricing.dimensionsAreaSqFtLabel(
              _selectedSpecification,
            ),
            'Material',
            widget.materialType,
          ),
          SizedBox(height: data.sy(10)),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.45)),
          SizedBox(height: data.sy(10)),
          infoRow(
            'Gauge',
            WindowEstimateMaterialPricing.gaugeOrPlaceholder(
              _selectedSpecification,
              widget.materialType,
            ),
            'Window Color',
            WindowEstimateMaterialPricing.frameColorLabel(
              _selectedSpecification,
              widget.materialType,
            ),
          ),
          SizedBox(height: data.sy(10)),
          infoRow(
            'Glazing Type',
            WindowEstimateMaterialPricing.glazingLabel(_selectedSpecification),
            'Panels',
            '${WindowEstimateMaterialPricing.panelCount(_selectedSpecification)}',
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            child: _showMoreSummaryDetails
                ? Column(
                    children: [
                      SizedBox(height: data.sy(10)),
                      infoRow(
                        'Number of windows',
                        '${_windowEstimatesData.length}',
                        'Georgian Bar',
                        WindowEstimateMaterialPricing.georgianBarLabel(
                          _selectedSpecification,
                        ),
                      ),
                      SizedBox(height: data.sy(10)),
                      infoRow(
                        'Frame Width',
                        '${_selectedSpecification['frame_width'] ?? '-'}',
                        'Glass Type',
                        '${_selectedSpecification['glass_type'] ?? '-'}',
                      ),
                      SizedBox(height: data.sy(10)),
                      infoRow(
                        'Frame Depth',
                        '${_selectedSpecification['frame_depth'] ?? '-'}',
                        'Opening Type',
                        WindowEstimateMaterialPricing.operationLabel(
                          _selectedSpecification,
                        ),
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
                onTap: () => _deleteEstimate(),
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

  Future<void> _saveEstimate() async {
    if (!_validatePricing()) return;
    final saved = await _estimateActionCubit.saveEstimate(
      EstimateDraft(
        designId: widget.designId,
        title: widget.title,
        folderIconId: widget.folderIconId,
        flowLabel: widget.materialType,
        previewImageAsset: widget.previewImageAsset,
        windowEstimates: _windowEstimatesData.isEmpty
            ? List.generate(
                _windowNames.length,
                (_) => WindowEstimateDraft.defaults().toJson(),
              )
            : _windowEstimatesData.map((draft) => draft.toJson()).toList(),
      ),
      total: _pricingCubit.state.total,
    );
    if (!saved && mounted) {
      showEstimateActionFailure(context, _estimateActionCubit.state);
    }
  }


  Future<void> _shareEstimate() async {
    if (!_validatePricing()) return;
    try {
      await getIt<ShareEstimateUseCase>()(
        title: widget.title,
        rows: {
          'Material': widget.materialType,
          'Windows': '${_windowNames.length}',
          for (final row in _pricingCubit.state.rows)
            row.label: 'PKR ${row.total.toStringAsFixed(2)}',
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

  bool _validatePricing() {
    if (_pricingCubit.state.ready) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _pricingCubit.state.error ??
              'Please wait for material pricing to load.',
        ),
      ),
    );
    return false;
  }

  void _editEstimate() {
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
        materialType: widget.materialType,
        folderIconId: widget.folderIconId,
      ),
    );
  }

  Future<void> _deleteEstimate() async {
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
