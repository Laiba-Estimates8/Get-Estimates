import 'package:app/app/router/app_router.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_pdf_builder.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_pdf_share.dart';
import 'package:app/shared/widgets/embedded_svg_picture.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/features/notifications/domain/entities/homeowner_notification_payload.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_feature_access.dart';
import 'package:app/features/estimates/shared/data/services/material_pricing_service.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/app_success_feedback.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_marketplace_cta_button.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/summary/home_owner_summary_image_uris.dart';
import 'package:app/shared/widgets/summary/home_owner_summary_product_image_preview.dart';
import 'package:app/features/bid_projects/data/services/marketplace_bid_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:intl/intl.dart';

class HomeOwnerAluminumPanelsSummaryPage extends StatefulWidget {
  const HomeOwnerAluminumPanelsSummaryPage({
    super.key,
    required this.designId,
    required this.title,
    this.previewImageAsset,
    this.previewImageUrl,
    this.previewImageAssets,
    this.flowLabel = 'Aluminum Panels',
    this.lengthText = '0',
    this.heightText = '0',
    this.viewingSavedEstimate = false,
    this.savedEstimateFirestoreDocId,
  });

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final String designId;
  final String title;
  final String? previewImageAsset;
  final String? previewImageUrl;
  final List<String>? previewImageAssets;
  final String flowLabel;
  final String lengthText;
  final String heightText;
  final bool viewingSavedEstimate;
  final String? savedEstimateFirestoreDocId;

  @override
  State<HomeOwnerAluminumPanelsSummaryPage> createState() =>
      _HomeOwnerAluminumPanelsSummaryPageState();
}

class _HomeOwnerAluminumPanelsSummaryPageState
    extends State<HomeOwnerAluminumPanelsSummaryPage> {
  static const _fallbackPreviewImageAsset = 'assets/images/frame_12.png';
  static final _pkrNumberFormat = NumberFormat.decimalPattern();

  static const _savedEditBorderLight = Color(0xFFE0E0E0);
  static const _savedEditBorderDark = Color(0xFF4A4A4A);
  static const _savedDeleteBg = Color(0xFFD81B43);
  static const _savedDeleteFg = Color(0xFFFFFFFF);

  /// Matches aluminum panel details handle buttons / pricing index 0–3.
  static const _handleProfileLabels = [
    'Round Collar',
    'Straight Collar',
    'Straight Collar with Lines',
    'Straight Collar with Grains (Imported)',
  ];

  int _panelCount = 1;
  int _selectedPanelIndex = 0;
  String _lengthText = '0';
  String _heightText = '0';
  List<Map<String, dynamic>> _panelDrafts = [];
  bool _marketplacePosted = false;
  String _folderIconId = EstimateFolderIcons.defaultId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _refreshMarketplacePosted(),
    );
  }

  Future<void> _refreshMarketplacePosted() async {
    final posted = await MarketplaceBidService().hasActiveListingForDesign(
      widget.designId,
    );
    if (mounted) setState(() => _marketplacePosted = posted);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = RouteArgs.fromObject(
      ModalRoute.of(context)?.settings.arguments,
    );
    _folderIconId = EstimateFolderIcons.resolvedIdFromArgumentsMap(args);
    final count = RouteArgs.intValue(args, 'panelCount') ?? 1;
    final idx = RouteArgs.intValue(args, 'selectedPanelIndex') ?? 0;
    _panelCount = count < 1 ? 1 : count;
    _selectedPanelIndex = idx.clamp(0, _panelCount - 1).toInt();
    _lengthText = RouteArgs.string(args, 'length') ?? widget.lengthText;
    _heightText = RouteArgs.string(args, 'height') ?? widget.heightText;
    final rawDrafts = args['panelDrafts'];
    if (rawDrafts is List) {
      _panelDrafts = [
        for (final e in rawDrafts)
          if (e is Map) Map<String, dynamic>.from(e),
      ];
    } else {
      _panelDrafts = <Map<String, dynamic>>[];
    }
    while (_panelDrafts.length < _panelCount) {
      _panelDrafts.add(<String, dynamic>{});
    }
    if (_panelDrafts.length > _panelCount) {
      _panelDrafts = _panelDrafts.sublist(0, _panelCount);
    }
  }

  static int? _readIntField(Map<String, dynamic> map, String key) {
    final v = map[key];
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString().trim());
  }

  Map<String, dynamic> _activeDraft() {
    if (_panelDrafts.isEmpty) return const {};
    if (_selectedPanelIndex < 0 || _selectedPanelIndex >= _panelDrafts.length) {
      return const {};
    }
    return _panelDrafts[_selectedPanelIndex];
  }

  String _handleProfileDisplay(Map<String, dynamic> draft) {
    final raw = (draft['handleProfile'] ?? '').toString().trim();
    if (raw.isNotEmpty) return raw;
    final idx = _readIntField(draft, 'handleProfileIndex');
    if (idx != null && idx >= 0 && idx < _handleProfileLabels.length) {
      return _handleProfileLabels[idx];
    }
    return '-';
  }

  String _formatPkr(double value, {int decimals = 2}) {
    final fixed = value.toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final whole = double.tryParse(parts.first) ?? value;
    final formattedWhole = _pkrNumberFormat.format(whole);
    if (decimals <= 0) return 'PKR $formattedWhole';
    final frac = parts.length > 1 ? parts[1] : '0' * decimals;
    return 'PKR $formattedWhole.$frac';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ResponsivePage(
      designWidth: HomeOwnerAluminumPanelsSummaryPage._designWidth,
      designHeight: HomeOwnerAluminumPanelsSummaryPage._designHeight,
      backgroundColor: isDark
          ? AppColors.darkBackground
          : const Color(0xFFF0F5F3),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        return Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                homeOwnerTabletInset(data),
                data.sy(59),
                homeOwnerTabletInset(data),
                data.homeOwnerShellNavOverlayHeight(context),
              ),
              child: Column(
                children: [
                  _buildTopBar(data),
                  SizedBox(height: data.sy(24)),
                  if (_panelCount > 1) ...[
                    _buildPanelTabs(data),
                    SizedBox(height: data.sy(14)),
                  ],
                  _buildDesignPreviewCard(data),
                  SizedBox(height: data.sy(18)),
                  _buildFigmaSummaryCardLive(data),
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
                disableActiveState: true,
                useViewPaddingBottomInset: true,
                onTabSelected: (i) =>
                    HomeOwnerBottomNav.navigateToDashboardTab(context, i),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPanelTabs(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Align(
      alignment: Alignment.center,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < _panelCount; i++) ...[
              if (i > 0) SizedBox(width: data.sx(12)),
              InkWell(
                onTap: () => setState(() => _selectedPanelIndex = i),
                borderRadius: BorderRadius.circular(data.sr(14)),
                child: Container(
                  width: data.sx(95.3).clamp(90.0, 100.0),
                  height: data.sy(60).clamp(54.0, 64.0),
                  decoration: BoxDecoration(
                    gradient: _selectedPanelIndex == i
                        ? AppColors.primaryGrGradient
                        : null,
                    color: _selectedPanelIndex == i
                        ? null
                        : isDark
                        ? AppColors.darkSurface.withValues(alpha: 0.85)
                        : Colors.white.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(data.sr(14)),
                    border: Border.all(
                      color: _selectedPanelIndex == i
                          ? Colors.transparent
                          : isDark
                          ? AppColors.darkBorder
                          : Colors.white.withValues(alpha: 0.6),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x10000000),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      'Panel ${i + 1}',
                      style: TextStyle(
                        color: _selectedPanelIndex == i
                            ? Colors.white
                            : isDark
                            ? AppColors.darkText
                            : const Color(0xFF4A5565),
                        fontWeight: FontWeight.w500,
                        fontSize: data.sp(12).clamp(11.0, 12.0),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: 'Aluminum Panels',
      foregroundColor: isDark ? AppColors.darkText : const Color(0xFF090909),
      onBack: () => Navigator.of(context).pop(),
    );
  }

  List<String> _summaryPreviewUris() {
    return homeOwnerCoalesceSummaryImageUris(
      previewImageAssets: widget.previewImageAssets,
      single:
          (widget.previewImageUrl != null &&
              widget.previewImageUrl!.trim().isNotEmpty)
          ? widget.previewImageUrl
          : widget.previewImageAsset,
    );
  }

  Widget _buildDesignPreviewCard(ResponsivePageData data) {
    return HomeOwnerSummaryProductImagePreview(
      data: data,
      imageUris: _summaryPreviewUris(),
      fallbackAsset: _fallbackPreviewImageAsset,
      title: widget.title,
      frameBackground: Colors.white,
    );
  }

  Widget _buildFigmaSummaryCardLive(ResponsivePageData data) {
    final lengthFt = _parseDimension(_lengthText);
    final heightFt = _parseDimension(_heightText);
    final perPanelAreaSqFt = MaterialPricingDoc.rectAreaSqFtFromFeet(
      lengthFt,
      heightFt,
    );
    final totalAreaSqFt = perPanelAreaSqFt * _panelCount;

    return StreamBuilder<MaterialPricingDoc>(
      stream: MaterialPricingService.watch(),
      builder: (context, snap) {
        final doc = snap.data ?? MaterialPricingDoc.defaults();
        final draft = _activeDraft();
        final handleIdx = _readIntField(draft, 'handleProfileIndex');
        final glassType = (draft['glassType'] ?? '').toString().trim();
        final glassColor = (draft['glassColor'] ?? '').toString().trim();
        final panelColor = (draft['panelColor'] ?? '').toString().trim();

        final glassPricingInput = <String, dynamic>{
          'glass_type': glassType.isEmpty ? 'Non Tempered' : glassType,
          'glass_color': glassColor.isEmpty ? 'Clear' : glassColor,
        };

        final panelRate = doc.rateFor('wardrobe_panels.aluminum');
        final clearGlass = doc.clearGlassPkrSqft('aluminum', glassPricingInput);
        final tint = doc.glassColorAddonPkrSqft(glassPricingInput);
        final handleRate = doc.aluminumPanelHandleProfilePkrSqft(handleIdx);
        final importedFinish = doc
            .aluminumWardrobeImportedPanelFinishAddonPkrSqft(
              handleIdx,
              panelColor,
            );
        final ratePerSqFt =
            panelRate + handleRate + clearGlass + tint + importedFinish;
        final total = totalAreaSqFt * ratePerSqFt;

        return _buildFigmaSummaryCard(
          data,
          areaSqFt: totalAreaSqFt,
          total: total,
          draft: draft,
        );
      },
    );
  }

  Widget _buildFigmaSummaryCard(
    ResponsivePageData data, {
    required double areaSqFt,
    required double total,
    required Map<String, dynamic> draft,
  }) {
    final handle = _handleProfileDisplay(draft);
    final glassType = (draft['glassType'] ?? '').toString().trim();
    final glassColor = (draft['glassColor'] ?? '').toString().trim();
    final panelColor = (draft['panelColor'] ?? '').toString().trim();

    Widget labelValue({
      required String label,
      required String value,
      CrossAxisAlignment align = CrossAxisAlignment.start,
      TextAlign valueAlign = TextAlign.left,
    }) {
      return Column(
        crossAxisAlignment: align,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: data.sp(14).clamp(12.0, 14.0),
              fontWeight: FontWeight.w400,
              height: 20 / 14,
            ),
          ),
          SizedBox(height: data.sy(2)),
          Text(
            value,
            textAlign: valueAlign,
            style: TextStyle(
              color: Colors.white,
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
              height: 24 / 16,
              letterSpacing: -0.3,
            ),
          ),
        ],
      );
    }

    Widget twoColRow({
      required String leftLabel,
      required String leftValue,
      required String rightLabel,
      required String rightValue,
    }) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: labelValue(label: leftLabel, value: leftValue),
          ),
          SizedBox(width: data.sx(16)),
          Expanded(
            child: labelValue(label: rightLabel, value: rightValue),
          ),
        ],
      );
    }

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
        boxShadow: AppColors.summaryPrimaryCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Estimated Price',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(16).clamp(14.0, 16.0),
                  fontWeight: FontWeight.w600,
                  height: 24 / 16,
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
                    height: 15 / 10,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(16)),
          Text(
            'Aluminum Panels Final Specifications',
            style: TextStyle(
              color: Colors.white,
              fontSize: data.sp(16).clamp(14.0, 16.0),
              fontWeight: FontWeight.w500,
              letterSpacing: -0.3,
              height: 16 / 16,
            ),
          ),
          SizedBox(height: data.sy(16)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: labelValue(
                  label: 'Dimensions',
                  value: '${areaSqFt.toStringAsFixed(2)} sq ft',
                ),
              ),
              SizedBox(width: data.sx(16)),
              Expanded(
                child: labelValue(
                  label: 'Material',
                  value: 'Aluminum',
                  align: CrossAxisAlignment.end,
                  valueAlign: TextAlign.right,
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(14)),
          Container(
            width: double.infinity,
            height: 1,
            color: const Color(0x80FFFFFF),
          ),
          SizedBox(height: data.sy(16)),
          twoColRow(
            leftLabel: 'Panels',
            leftValue: '$_panelCount',
            rightLabel: 'Selected Panel',
            rightValue: 'Panel ${_selectedPanelIndex + 1}',
          ),
          SizedBox(height: data.sy(16)),
          twoColRow(
            leftLabel: 'Handle Profile',
            leftValue: handle,
            rightLabel: 'Glass Type',
            rightValue: glassType.isEmpty ? '-' : glassType,
          ),
          SizedBox(height: data.sy(16)),
          twoColRow(
            leftLabel: 'Glass Color',
            leftValue: glassColor.isEmpty ? '-' : glassColor,
            rightLabel: 'Panel Color',
            rightValue: panelColor.isEmpty ? '-' : panelColor,
          ),
          SizedBox(height: data.sy(22)),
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
                  height: 27 / 18,
                ),
              ),
              const Spacer(),
              Text(
                _formatPkr(total),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(24).clamp(20.0, 24.0),
                  fontWeight: FontWeight.w700,
                  height: 36 / 24,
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
                height: 15 / 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final savedEditBg = isDark
        ? AppColors.darkSurface
        : const Color(0xFFFFFFFF);
    final savedEditBorder = isDark
        ? _savedEditBorderDark
        : _savedEditBorderLight;
    final savedEditFg = isDark ? AppColors.darkText : const Color(0xFF000000);
    final downloadBg = isDark ? AppColors.darkSurface : Colors.white;
    if (widget.viewingSavedEstimate) {
      final pillR = data.sr(18).clamp(16.0, 22.0);
      final actionH = data.sy(50).clamp(46.0, 54.0);
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _savedEstimatePillButton(
                  data,
                  height: actionH,
                  borderRadius: pillR,
                  backgroundColor: savedEditBg,
                  border: Border.all(color: savedEditBorder, width: 1),
                  foregroundColor: savedEditFg,
                  icon: Icons.edit_outlined,
                  label: 'Edit',
                  onTap: _editSavedEstimate,
                  fontSize: 12,
                ),
              ),
              SizedBox(width: data.sx(6)),
              Expanded(
                child: _savedEstimatePillButton(
                  data,
                  height: actionH,
                  borderRadius: pillR,
                  backgroundColor: _savedDeleteBg,
                  border: null,
                  foregroundColor: _savedDeleteFg,
                  icon: Icons.delete_outline,
                  label: 'Delete',
                  onTap: _confirmDeleteSavedEstimate,
                  fontSize: 12,
                ),
              ),
              SizedBox(width: data.sx(6)),
              Expanded(
                flex: 2,
                child: _savedEstimatePillButton(
                  data,
                  height: actionH,
                  borderRadius: pillR,
                  backgroundColor: downloadBg,
                  border: Border.all(color: const Color(0xFF4C8F70), width: 1),
                  foregroundColor: const Color(0xFF4C8F70),
                  icon: Icons.download_rounded,
                  svgAsset: 'assets/images/material-symbols_download.svg',
                  label: 'Download & Share',
                  onTap: _downloadAndShare,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(12)),
          HomeOwnerMarketplaceCtaButton(
            data: data,
            posted: _marketplacePosted,
            onPost: _postInMarketplace,
            borderRadius: pillR,
            height: data.sy(50).clamp(46.0, 54.0),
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
        HomeOwnerMarketplaceCtaButton(
          data: data,
          posted: _marketplacePosted,
          onPost: _postInMarketplace,
        ),
      ],
    );
  }

  Widget _savedEstimatePillButton(
    ResponsivePageData data, {
    required double height,
    required double borderRadius,
    required Color backgroundColor,
    required Color foregroundColor,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    BoxBorder? border,
    String? svgAsset,
    double fontSize = 14,
  }) {
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(borderRadius),
          border: border,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(borderRadius),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: data.sx(6)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (svgAsset != null)
                    EmbeddedSvgPicture.asset(
                      svgAsset,
                      width: data.sr(16),
                      height: data.sr(16),
                    )
                  else
                    Icon(icon, color: foregroundColor, size: data.sr(16)),
                  SizedBox(width: data.sx(4)),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: foregroundColor,
                        fontSize: data.sp(fontSize).clamp(10.0, 14.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _editSavedEstimate() {
    Navigator.of(context).pushNamed(
      AppRouter.homeOwnerAluminumPanelsDetails,
      arguments: <String, dynamic>{
        'panelCount': _panelCount,
        'panelDrafts': _panelDrafts,
        'length': _lengthText,
        'height': _heightText,
        'estimateName': widget.title,
        'existingEstimateDesignId': widget.designId,
        'prefillFolderIconId': _folderIconId,
        if ((widget.previewImageAsset ?? '').trim().isNotEmpty)
          'previewImageAsset': widget.previewImageAsset!.trim(),
        if ((widget.previewImageUrl ?? '').trim().isNotEmpty)
          'previewImageUrl': widget.previewImageUrl!.trim(),
        if (widget.previewImageAssets != null)
          'previewImageAssets': widget.previewImageAssets,
      },
    );
  }

  Future<void> _confirmDeleteSavedEstimate() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete estimate?'),
        content: const Text(
          'This removes the estimate from My Estimates on this device and from the cloud if you are signed in.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final user = FirebaseAuth.instance.currentUser;
    final docId = widget.savedEstimateFirestoreDocId?.trim();
    try {
      if (docId != null && docId.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('saved_estimates')
            .doc(docId)
            .delete();
      } else if (user != null) {
        await FirebaseFirestore.instance
            .collection('saved_estimates')
            .doc('${user.uid}_${widget.designId}')
            .delete();
      }
    } catch (e) {
      appDebugLog('Delete saved estimate error: $e');
      if (mounted) {
        await AppMessagePopup.show(
          context,
          message: 'Could not remove cloud copy: $e',
          isError: true,
        );
      }
    }

    HomeownerEstimateFeatureAccess.deleteEstimate(widget.designId);
    if (mounted) Navigator.of(context).pop();
  }

  Widget _outlineActionButton(
    ResponsivePageData data, {
    required IconData icon,
    String? svgAsset,
    required String label,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: data.sy(46).clamp(42.0, 46.0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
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
                EmbeddedSvgPicture.asset(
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = data.sy(46).clamp(42.0, 46.0);
    return SizedBox(
      width: data.sx(96).clamp(86.0, 102.0),
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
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
                EmbeddedSvgPicture.asset(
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
    final s = raw.trim().toLowerCase().replaceAll('ft', '').trim();
    final normalized = s.replaceAll(RegExp(r'[^0-9.]'), '');
    if (normalized.isEmpty) return 0;
    return double.tryParse(normalized) ?? 0;
  }

  Future<void> _saveToFirebaseAndLocal({bool triggerGlow = true}) async {
    HomeownerEstimateFeatureAccess.saveEstimate(
      designId: widget.designId,
      title: widget.title,
      triggerGlow: triggerGlow,
    );
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final docId = '${user.uid}_${widget.designId}';
        final estPayload = <String, dynamic>{
          'userId': user.uid,
          'designId': widget.designId,
          'title': widget.title,
          'type': widget.flowLabel,
          'lengthText': _lengthText,
          'heightText': _heightText,
          'panelCount': _panelCount,
          'panelDrafts': _panelDrafts,
          if ((widget.previewImageUrl ?? '').trim().isNotEmpty)
            'previewImageUrl': widget.previewImageUrl!.trim(),
          if ((widget.previewImageAsset ?? '').trim().isNotEmpty)
            'previewImageAsset': widget.previewImageAsset!.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
        };
        EstimateFolderIcons.putFolderIconId(estPayload, _folderIconId);
        await FirebaseFirestore.instance
            .collection('saved_estimates')
            .doc(docId)
            .set(estPayload, SetOptions(merge: true));
        await FirebaseFirestore.instance.collection('notifications').add({
          'targetUserId': user.uid,
          'title': 'Estimate Saved',
          'message':
              'Your estimate "${widget.title}" has been saved to My Estimates.',
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
          'type': 'success',
          kHomeownerNotificationActionKey: homeownerNotificationActionValue(
            HomeownerNotificationAction.estimateSaved,
          ),
          'savedEstimateDocId': docId,
          'designId': widget.designId,
        });
      } catch (e) {
        appDebugLog('Firebase save error: $e');
      }
    }
  }

  Future<void> _saveEstimate() async {
    await _saveToFirebaseAndLocal();
    if (!mounted) return;
    await AppSuccessFeedback.show(context, 'Estimate saved successfully.');
  }

  Future<void> _downloadAndShare() async {
    await homeOwnerShareEstimatePdf(
      context,
      filename: '${widget.title.replaceAll(' ', '_')}_estimate.pdf',
      buildPdf: () async {
        final flowLabel = widget.flowLabel;
        final draft = _activeDraft();
        final handle = _handleProfileDisplay(draft);
        final glassType = (draft['glassType'] ?? '').toString().trim();
        final glassColor = (draft['glassColor'] ?? '').toString().trim();
        final panelColor = (draft['panelColor'] ?? '').toString().trim();
        final lengthFt = _parseDimension(_lengthText);
        final heightFt = _parseDimension(_heightText);
        final perPanelAreaSqFt = MaterialPricingDoc.rectAreaSqFtFromFeet(
          lengthFt,
          heightFt,
        );
        final totalAreaSqFt = perPanelAreaSqFt * _panelCount;
        final totalPkr = (await _aluminumPanelsMarketplaceBudgetPkr())
            .toDouble();
        final imageUris = homeOwnerCoalesceSummaryImageUris(
          previewImageAssets: widget.previewImageAssets,
          single:
              (widget.previewImageUrl != null &&
                  widget.previewImageUrl!.trim().isNotEmpty)
              ? widget.previewImageUrl
              : widget.previewImageAsset,
        );
        final specRows = <({String label, String value})>[
          (
            label: 'Dimensions (sq ft)',
            value: '${totalAreaSqFt.toStringAsFixed(2)} sq ft',
          ),
          (label: 'Material', value: 'Aluminum'),
          (label: 'Panels', value: '$_panelCount'),
          (label: 'Selected Panel', value: 'Panel ${_selectedPanelIndex + 1}'),
          (label: 'Handle Profile', value: handle),
          (label: 'Glass Type', value: glassType.isEmpty ? '—' : glassType),
          (label: 'Glass Color', value: glassColor.isEmpty ? '—' : glassColor),
          (label: 'Panel Color', value: panelColor.isEmpty ? '—' : panelColor),
        ];
        return HomeOwnerEstimatePdfBuilder.buildSingle(
          flowTitle: '$flowLabel Estimate',
          estimateTitle: widget.title,
          specRows: specRows,
          estimatedAmountPkr: totalPkr,
          selectionFieldLabel: 'Material',
          selectionLabel: 'Aluminum',
          sectionTitle: 'Panel ${_selectedPanelIndex + 1}',
          inspirationDesignId: widget.designId,
          productTitle: widget.title,
          previewImageUrl: widget.previewImageUrl,
          previewImageAssets: imageUris,
          fallbackPreviewAsset:
              widget.previewImageAsset ?? _fallbackPreviewImageAsset,
        );
      },
    );
  }

  /// Matches [_buildFigmaSummaryCardLive] total (admin material pricing).
  Future<int> _aluminumPanelsMarketplaceBudgetPkr() async {
    final snap = await FirebaseFirestore.instance
        .collection('app_config')
        .doc('material_pricing')
        .get();
    final doc = MaterialPricingDoc.fromFirestore(snap.data());
    final lengthFt = _parseDimension(_lengthText);
    final heightFt = _parseDimension(_heightText);
    final perPanelAreaSqFt = MaterialPricingDoc.rectAreaSqFtFromFeet(
      lengthFt,
      heightFt,
    );
    final totalAreaSqFt = perPanelAreaSqFt * _panelCount;
    final draft = _activeDraft();
    final handleIdx = _readIntField(draft, 'handleProfileIndex');
    final glassType = (draft['glassType'] ?? '').toString().trim();
    final glassColor = (draft['glassColor'] ?? '').toString().trim();
    final panelColor = (draft['panelColor'] ?? '').toString().trim();
    final glassPricingInput = <String, dynamic>{
      'glass_type': glassType.isEmpty ? 'Non Tempered' : glassType,
      'glass_color': glassColor.isEmpty ? 'Clear' : glassColor,
    };
    final panelRate = doc.rateFor('wardrobe_panels.aluminum');
    final clearGlass = doc.clearGlassPkrSqft('aluminum', glassPricingInput);
    final tint = doc.glassColorAddonPkrSqft(glassPricingInput);
    final handleRate = doc.aluminumPanelHandleProfilePkrSqft(handleIdx);
    final importedFinish = doc.aluminumWardrobeImportedPanelFinishAddonPkrSqft(
      handleIdx,
      panelColor,
    );
    final ratePerSqFt =
        panelRate + handleRate + clearGlass + tint + importedFinish;
    final total = totalAreaSqFt * ratePerSqFt;
    return total.round();
  }

  Future<void> _postInMarketplace() async {
    if (_marketplacePosted) return;
    await _saveToFirebaseAndLocal(triggerGlow: false);

    try {
      final budgetPkr = await _aluminumPanelsMarketplaceBudgetPkr();
      if (budgetPkr <= 0) {
        if (!mounted) return;
        await AppMessagePopup.show(
          context,
          message:
              'Could not compute a budget for this estimate. Check dimensions and try again.',
        );
        return;
      }
      await MarketplaceBidService().postBidProject(
        scope: 'wardrobe_panels_aluminum',
        projectTitle: widget.title,
        designId: widget.designId,
        estimatedAmountByApp: budgetPkr,
        estimatePayload: {
          'flowLabel': widget.flowLabel,
          'lengthText': _lengthText,
          'heightText': _heightText,
          'panelCount': _panelCount,
          'folderIconId': _folderIconId,
          ...homeOwnerMarketplacePreviewPayloadFields(_summaryPreviewUris()),
        },
      );
      HomeownerEstimateFeatureAccess.saveProject(
        designId: widget.designId,
        title: widget.title,
        windowsText: '$_panelCount panels',
      );
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        try {
          final estimateDocId = '${user.uid}_${widget.designId}';
          await FirebaseFirestore.instance.collection('notifications').add({
            'targetUserId': user.uid,
            'title': 'Project Posted',
            'message':
                'Your project "${widget.title}" is now live in the Marketplace. Fabricators can bid for 7 days.',
            'createdAt': FieldValue.serverTimestamp(),
            'isRead': false,
            'type': 'info',
            kHomeownerNotificationActionKey: homeownerNotificationActionValue(
              HomeownerNotificationAction.projectPosted,
            ),
            'savedEstimateDocId': estimateDocId,
            'designId': widget.designId,
          });
        } catch (e) {
          appDebugLog('Firebase notification error: $e');
        }
      }
      if (!mounted) return;
      setState(() => _marketplacePosted = true);
      await AppSuccessFeedback.show(context, 'Posted in marketplace.');
    } catch (e) {
      if (!mounted) return;
      await AppMessagePopup.show(
        context,
        message: 'Failed to post: $e',
        isError: true,
      );
    }
  }
}
