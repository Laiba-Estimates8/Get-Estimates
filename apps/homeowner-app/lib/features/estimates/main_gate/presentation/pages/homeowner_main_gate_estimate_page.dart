import 'package:app/features/estimates/shared/data/services/homeowner_estimate_pdf_builder.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_pdf_share.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/shared/widgets/embedded_svg_picture.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/estimates/shared/data/services/saved_estimate_cloud_service.dart';
import 'package:app/features/estimates/shared/presentation/support/estimate_draft_support.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_feature_access.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/app_success_feedback.dart';
import 'package:app/features/estimates/shared/presentation/widgets/home_owner_marketplace_cta_button.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/summary/home_owner_summary_image_uris.dart';
import 'package:app/shared/widgets/summary/home_owner_summary_product_image_preview.dart';
import 'package:app/features/bid_projects/data/services/marketplace_bid_service.dart';
import 'package:app/features/estimates/shared/data/services/material_estimate_pricing_subscription.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HomeOwnerMainGateEstimatePage extends StatefulWidget {
  const HomeOwnerMainGateEstimatePage({
    super.key,
    this.estimateName = 'Main Gate',
    this.lengthText = '0',
    this.heightText = '0',
    this.pillarOption = 'Without MS Pillar',
    this.automaticGate = false,
    this.previewImageAsset,
    this.previewImageAssets,
    this.flowLabel,
    this.materialPricePerSqft,
    this.productId,
    this.inspirationDesignId,
    this.productDescription,
    this.estimateSessionId,
    this.estimateDesignId,
    this.folderIconId = EstimateFolderIcons.defaultId,
    this.viewingSavedEstimate = false,
    this.savedEstimateFirestoreDocId,
    this.boardEstimateMode = false,
  });

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final String estimateName;
  final String lengthText;
  final String heightText;
  final String pillarOption;
  final bool automaticGate;
  final String? previewImageAsset;
  final List<String>? previewImageAssets;
  final String? flowLabel;

  /// From admin product upload (PKR / sq. ft.); estimate uses this instead of
  /// the default area rate when the user picked a gallery design with a price.
  final double? materialPricePerSqft;

  /// When set, [materialPricePerSqft] is read from `products/{productId}` if not passed above.
  final String? productId;

  /// Inspiration gallery design id (for PDF product details).
  final String? inspirationDesignId;

  /// Product description from gallery / product details (PDF fallback).
  final String? productDescription;

  /// From dimensions "Next": stable id segment for this estimate row (Firestore + local list).
  final int? estimateSessionId;

  /// When reopening from My Estimates, the saved `designId` (skips new session id).
  final String? estimateDesignId;

  /// Folder icon id from dimensions page ([EstimateFolderIcons]).
  final String folderIconId;

  /// Opened from My Estimates (Edit / Delete / Post instead of Save / Download).
  final bool viewingSavedEstimate;

  /// Firestore `saved_estimates` document id when opened from the cloud list.
  final String? savedEstimateFirestoreDocId;
  final bool boardEstimateMode;

  @override
  State<HomeOwnerMainGateEstimatePage> createState() =>
      _HomeOwnerMainGateEstimatePageState();
}

class _HomeOwnerMainGateEstimatePageState
    extends State<HomeOwnerMainGateEstimatePage> {
  static const _fallbackPreviewImageAsset =
      'assets/images/placeholder_image.png';
  static const _defaultPricePerSqft = 15.0;
  bool _isSavingBoardEstimate = false;

  bool get _showSavedActions => widget.viewingSavedEstimate;
  static const _adminPricingLineId = 'main_gates.default';

  /// Saved-estimate actions (Edit): white, light border, black label — design reference.
  static const _savedEditBg = Color(0xFFFFFFFF);
  static const _savedEditBorder = Color(0xFFE0E0E0);
  static const _savedEditFg = Color(0xFF000000);

  /// Saved-estimate actions (Delete): solid danger red — design reference.
  static const _savedDeleteBg = Color(0xFFD81B43);
  static const _savedDeleteFg = Color(0xFFFFFFFF);

  double _ratePerSqft = 0;
  double _automationFixedPricePkr = 0;
  bool _rateReady = false;
  bool _rateUnavailable = false;
  MaterialEstimateRateSource _rateSource =
      MaterialEstimateRateSource.codeFallback;
  MaterialEstimatePricingSubscription? _pricingSub;

  late String _designId;
  bool _marketplacePosted = false;

  String _computePersistedDesignId() {
    final preset = widget.estimateDesignId?.trim() ?? '';
    if (preset.isNotEmpty) return preset;
    final flow = widget.flowLabel ?? 'Main Gate';
    final normalizedFlow = flow.toLowerCase().replaceAll(' ', '-');
    final sid =
        widget.estimateSessionId ?? DateTime.now().millisecondsSinceEpoch;
    return '$normalizedFlow-estimate-$sid';
  }

  @override
  void initState() {
    super.initState();
    _designId = _computePersistedDesignId();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _refreshMarketplacePosted(),
    );
    final ex = widget.materialPricePerSqft;
    final pid = widget.productId?.trim() ?? '';
    // Product pricing resolves the selected pillar per sq ft and a separate fixed automation add-on.
    if (ex != null && ex > 0 && pid.isEmpty) {
      _ratePerSqft = ex;
      _rateReady = true;
      _rateSource = MaterialEstimateRateSource.explicitRouteArg;
      return;
    }
    _pricingSub = MaterialEstimatePricingSubscription(
      productId: widget.productId,
      productPillarLabelForMaterialMap: widget.pillarOption,
      automationGate: widget.automaticGate,
      adminPricingLineId: _adminPricingLineId,
      codeFallbackPerSqft: _defaultPricePerSqft,
      requireProductPrice: true,
      onProductPriceUnavailable: () {
        if (!mounted) return;
        setState(() {
          _rateReady = false;
          _rateUnavailable = true;
        });
      },
      onAutomationPriceChanged: (fixedPrice) {
        if (!mounted) return;
        setState(() => _automationFixedPricePkr = fixedPrice);
      },
      onChanged: (rate, source) {
        if (!mounted) return;
        setState(() {
          _ratePerSqft = rate;
          _rateReady = true;
          _rateUnavailable = false;
          _rateSource = source;
        });
      },
    )..start();
  }

  Future<void> _refreshMarketplacePosted() async {
    final posted = await MarketplaceBidService().hasActiveListingForDesign(
      _designId,
    );
    if (mounted) setState(() => _marketplacePosted = posted);
  }

  @override
  void dispose() {
    _pricingSub?.dispose();
    super.dispose();
  }

  bool _usedProductOrGalleryRate() {
    return _rateSource == MaterialEstimateRateSource.explicitRouteArg ||
        _rateSource == MaterialEstimateRateSource.productFirestore;
  }

  bool _ensureRateReadyForActions() {
    if (_rateReady) return true;
    AppMessagePopup.show(
      context,
      message: _rateUnavailable
          ? 'This product does not have a price for the selected gate option.'
          : 'Resolving material price… please try again in a moment.',
    );
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final length = _parseDimension(widget.lengthText);
    final height = _parseDimension(widget.heightText);
    final areaSqft = length * height;
    final ratePerSqft = _ratePerSqft;
    final total = _rateReady
        ? (areaSqft * ratePerSqft) +
              (widget.automaticGate ? _automationFixedPricePkr : 0)
        : 0.0;

    return ResponsivePage(
      designWidth: HomeOwnerMainGateEstimatePage._designWidth,
      designHeight: HomeOwnerMainGateEstimatePage._designHeight,
      backgroundColor: isDark
          ? AppColors.darkBackground
          : const Color(0xFFF5F5F5),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        return Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                homeOwnerTabletInset(data),
                data.sy(59),
                homeOwnerTabletInset(data),
                widget.boardEstimateMode
                    ? data.sy(24)
                    : data.homeOwnerShellNavOverlayHeight(context),
              ),
              child: Column(
                children: [
                  _buildTopBar(context, data),
                  SizedBox(height: data.sy(24)),
                  _buildDesignPreviewCard(data),
                  SizedBox(height: data.sy(18)),
                  _buildPriceCard(
                    data,
                    areaSqft: areaSqft,
                    total: total,
                    ratePerSqft: ratePerSqft,
                    rateReady: _rateReady,
                    rateUnavailable: _rateUnavailable,
                  ),
                  SizedBox(height: data.sy(16)),
                  _buildBottomActions(data),
                ],
              ),
            ),
            if (!widget.boardEstimateMode)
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

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    final flowLabel = widget.flowLabel ?? 'Main Gate';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: '$flowLabel Estimate',
      foregroundColor: isDark ? AppColors.darkText : const Color(0xFF090909),
      onBack: () => Navigator.of(context).pop(),
    );
  }

  Widget _buildDesignPreviewCard(ResponsivePageData data) {
    final uris = homeOwnerCoalesceSummaryImageUris(
      previewImageAssets: widget.previewImageAssets,
      single: widget.previewImageAsset,
    );
    return HomeOwnerSummaryProductImagePreview(
      data: data,
      imageUris: uris,
      fallbackAsset: _fallbackPreviewImageAsset,
      title: widget.flowLabel ?? 'Main Gate',
    );
  }

  Widget _buildPriceCard(
    ResponsivePageData data, {
    required double areaSqft,
    required double total,
    required double ratePerSqft,
    required bool rateReady,
    required bool rateUnavailable,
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
        boxShadow: AppColors.summaryPrimaryCardShadow,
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
                _priceRow(
                  data,
                  'Dimensions (${widget.lengthText} × ${widget.heightText})',
                  '${areaSqft.toStringAsFixed(2)} sq. ft.',
                ),
                SizedBox(height: data.sy(8)),
                _priceRow(data, 'Pillar Option', widget.pillarOption),
                SizedBox(height: data.sy(8)),
                _priceRow(
                  data,
                  'Automatic Gate',
                  widget.automaticGate ? 'Yes' : 'No',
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
                  if (rateUnavailable)
                    Text(
                      'Price unavailable',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(16).clamp(14.0, 16.0),
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else if (!rateReady)
                    SizedBox(
                      width: data.sr(28),
                      height: data.sr(28),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  else
                    Text(
                      'PKR. ${NumberFormat('#,##0.00').format(total)}',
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final outlineSurface = isDark ? AppColors.darkSurface : Colors.white;
    final outlineBorder = isDark
        ? AppColors.darkBorder
        : const Color(0xFF4C8F70);
    final outlineForeground = isDark
        ? AppColors.darkText
        : const Color(0xFF4C8F70);
    if (_showSavedActions) {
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
                  backgroundColor: _savedEditBg,
                  border: Border.all(color: _savedEditBorder, width: 1),
                  foregroundColor: _savedEditFg,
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
                  backgroundColor: outlineSurface,
                  border: Border.all(color: outlineBorder, width: 1),
                  foregroundColor: outlineForeground,
                  icon: Icons.download_rounded,
                  svgAsset: 'assets/images/material-symbols_download.svg',
                  label: 'Download & Share',
                  onTap: _downloadAndShare,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          if (!widget.boardEstimateMode) ...[
            SizedBox(height: data.sy(12)),
            HomeOwnerMarketplaceCtaButton(
              data: data,
              posted: _marketplacePosted,
              onPost: _postInMarketplace,
              borderRadius: pillR,
              height: data.sy(50).clamp(46.0, 54.0),
            ),
          ],
        ],
      );
    }

    if (widget.boardEstimateMode) {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isSavingBoardEstimate ? null : _saveEstimate,
              icon: _isSavingBoardEstimate
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.bookmark_add_outlined),
              label: Text(
                _isSavingBoardEstimate ? 'Saving...' : 'Save in your board',
              ),
            ),
          ),
          SizedBox(height: data.sy(12)),
          SizedBox(
            width: double.infinity,
            child: _outlineActionButton(
              data,
              backgroundColor: outlineSurface,
              borderColor: outlineBorder,
              foregroundColor: outlineForeground,
              icon: Icons.download_rounded,
              svgAsset: 'assets/images/material-symbols_download.svg',
              label: 'Download & Share',
              onTap: _downloadAndShare,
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
                backgroundColor: outlineSurface,
                borderColor: outlineBorder,
                foregroundColor: outlineForeground,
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
    if (!_ensureRateReadyForActions()) return;
    final flowLabel = widget.flowLabel ?? 'Main Gate';
    final preview = widget.previewImageAsset?.trim();
    AppRouter.push(
      context,
      AppRouter.homeOwnerSafetyGrillsDimensions,
      arguments: <String, dynamic>{
        'flowKind': 'mainGate',
        'flowLabel': flowLabel,
        if (preview != null && preview.isNotEmpty) 'previewImageAsset': preview,
        if (widget.productId != null && widget.productId!.trim().isNotEmpty)
          'productId': widget.productId,
        'materialPricePerSqft': widget.materialPricePerSqft ?? _ratePerSqft,
        'prefillEstimateName': widget.estimateName,
        'prefillLength': widget.lengthText,
        'prefillHeight': widget.heightText,
        'prefillPillarOption': widget.pillarOption,
        'prefillAutomaticGate': widget.automaticGate,
        'existingEstimateDesignId': _designId,
        'prefillFolderIconId': widget.folderIconId,
        if (widget.boardEstimateMode) 'boardEstimateMode': true,
        if (widget.boardEstimateMode) 'boardEstimateId': _designId,
      },
    );
  }

  Future<void> _confirmDeleteSavedEstimate() async {
    final ok = await AppMessagePopup.confirm(
      context,
      title: 'Delete estimate?',
      message: widget.boardEstimateMode
          ? 'This permanently removes the estimate from this Build Board.'
          : 'This removes the estimate from My Estimates on this device and from the cloud if you are signed in.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok || !mounted) return;

    final docId = widget.savedEstimateFirestoreDocId?.trim();
    try {
      if (widget.boardEstimateMode) {
        await HomeownerEstimateFeatureAccess.deleteEstimate(_designId);
        if (mounted) Navigator.of(context).pop();
        return;
      }
      await const SavedEstimateCloudService().deleteEstimate(
        designId: _designId,
        savedEstimateFirestoreDocId: docId,
        screenName: 'HomeOwnerMainGateEstimatePage',
      );
    } catch (e) {
      HomeownerLogger.repositoryWriteError(
        feature: 'estimates',
        route: 'HomeOwnerMainGateEstimatePage',
        operation: 'deleteSavedEstimateUi',
        durationMs: 0,
        error: e,
        fields: <String, Object?>{
          'designId': _designId,
          'savedEstimateFirestoreDocId': docId,
        },
      );
      if (mounted) {
        await AppMessagePopup.show(
          context,
          message: 'Could not remove cloud copy: $e',
          isError: true,
        );
      }
    }

    await HomeownerEstimateFeatureAccess.deleteEstimate(_designId);
    if (mounted) Navigator.of(context).pop();
  }

  Widget _outlineActionButton(
    ResponsivePageData data, {
    required Color backgroundColor,
    required Color borderColor,
    required Color foregroundColor,
    required IconData icon,
    String? svgAsset,
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: data.sy(46).clamp(42.0, 46.0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(data.sr(12)),
          border: Border.all(color: borderColor),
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
                Icon(icon, color: foregroundColor, size: data.sr(18)),
              SizedBox(width: data.sx(10)),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foregroundColor,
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
    final backgroundColor = isDark ? AppColors.darkSurface : Colors.white;
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFF4C8F70);
    final foregroundColor = isDark
        ? AppColors.darkText
        : const Color(0xFF4C8F70);
    final size = data.sy(46).clamp(42.0, 46.0);
    return SizedBox(
      width: data.sx(96).clamp(86.0, 102.0),
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(data.sr(12)),
          border: Border.all(color: borderColor),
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
                Icon(icon, color: foregroundColor, size: data.sr(16)),
              SizedBox(width: data.sx(6)),
              Text(
                label,
                style: TextStyle(
                  color: foregroundColor,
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

  Future<bool> _saveEstimateToFirebaseAndLocal() async {
    if (!_rateReady) return false;
    final flowLabel = widget.flowLabel ?? 'Main Gate';
    final title = widget.estimateName.trim().isEmpty
        ? flowLabel
        : widget.estimateName.trim();

    final preview = widget.previewImageAsset?.trim();

    final length = _parseDimension(widget.lengthText);
    final height = _parseDimension(widget.heightText);
    final areaSqft = length * height;
    final ratePerSqft = _ratePerSqft;
    final automationAddOn = widget.automaticGate ? _automationFixedPricePkr : 0;
    final total = (areaSqft * ratePerSqft) + automationAddOn;

    final payload = <String, dynamic>{
      'type': flowLabel,
      'lengthText': widget.lengthText,
      'heightText': widget.heightText,
      'pillarOption': widget.pillarOption,
      'automaticGate': widget.automaticGate,
      if (widget.boardEstimateMode) 'boardEstimateMode': true,
      'total': total,
      'materialPricePerSqft': ratePerSqft,
      'automationPriceFixedPkr': automationAddOn,
    };
    final pImg = widget.previewImageAsset?.trim();
    if (pImg != null && pImg.isNotEmpty) {
      payload['previewImageAsset'] = pImg;
    }
    final pMulti = widget.previewImageAssets;
    if (pMulti != null && pMulti.isNotEmpty) {
      payload['previewImageAssets'] = pMulti;
    }
    final pid = widget.productId?.trim();
    if (pid != null && pid.isNotEmpty) {
      payload['productId'] = pid;
    }
    final inspirationDesignId = widget.inspirationDesignId?.trim();
    if (inspirationDesignId != null && inspirationDesignId.isNotEmpty) {
      payload['inspirationDesignId'] = inspirationDesignId;
    }
    final productDescription = widget.productDescription?.trim();
    if (productDescription != null && productDescription.isNotEmpty) {
      payload['productDescription'] = productDescription;
    }
    await HomeownerEstimateFeatureAccess.saveEstimate(
      designId: _designId,
      title: title,
      folderIconId: widget.folderIconId,
      flowLabel: flowLabel,
      lengthText: widget.lengthText,
      heightText: widget.heightText,
      pillarOption: widget.pillarOption,
      previewImageAsset: (preview != null && preview.isNotEmpty)
          ? preview
          : null,
      productId: widget.productId?.trim().isNotEmpty == true
          ? widget.productId!.trim()
          : null,
      inspirationDesignId: widget.inspirationDesignId?.trim().isNotEmpty == true
          ? widget.inspirationDesignId!.trim()
          : null,
      productDescription: widget.productDescription?.trim().isNotEmpty == true
          ? widget.productDescription!.trim()
          : null,
      materialPricePerSqft: _ratePerSqft,
      detailPayload: payload,
      triggerGlow: !widget.boardEstimateMode,
    );
    if (widget.boardEstimateMode) {
      return true;
    }
    final result = await const SavedEstimateCloudService().saveEstimate(
      designId: _designId,
      title: title,
      payload: payload,
      folderIconId: widget.folderIconId,
      screenName: 'HomeOwnerMainGateEstimatePage',
    );
    await HomeownerEstimateFeatureAccess.deleteDraft(
      EstimateDraftFlowTypes.linear('mainGate'),
    );
    return result.status != SavedEstimateCloudStatus.failure;
  }

  Future<void> _saveEstimate() async {
    if (!_ensureRateReadyForActions()) return;
    if (widget.boardEstimateMode && _isSavingBoardEstimate) return;
    if (widget.boardEstimateMode) {
      setState(() => _isSavingBoardEstimate = true);
    }
    final cloudOk = await _saveEstimateToFirebaseAndLocal();
    if (!mounted) return;
    if (widget.boardEstimateMode) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Estimate saved in your board.'),
            duration: Duration(milliseconds: 1200),
          ),
        );
      Navigator.of(context).popUntil(
        (route) =>
            route.settings.name == AppRouter.homeOwnerBuildCategoryFolder ||
            route.isFirst,
      );
      return;
    }
    if (!const SavedEstimateCloudService().isSignedIn) {
      await AppMessagePopup.show(
        context,
        message:
            'Estimate saved on this device. Sign in to sync to My Estimates in the cloud.',
      );
    } else if (cloudOk) {
      await AppSuccessFeedback.show(context, 'Estimate saved successfully.');
    } else {
      await AppMessagePopup.show(
        context,
        message:
            'Saved on this device only. Cloud sync failed — check connection and try again.',
        isError: true,
      );
    }
  }

  Future<void> _downloadAndShare() async {
    if (!_ensureRateReadyForActions()) return;
    final flowLabel = widget.flowLabel ?? 'Main Gate';
    final title = widget.estimateName.trim().isEmpty
        ? flowLabel
        : widget.estimateName.trim();
    final length = _parseDimension(widget.lengthText);
    final height = _parseDimension(widget.heightText);
    final areaSqft = length * height;
    final automationAddOn = widget.automaticGate ? _automationFixedPricePkr : 0;
    final total = (areaSqft * _ratePerSqft) + automationAddOn;
    final imageUris = homeOwnerCoalesceSummaryImageUris(
      previewImageAssets: widget.previewImageAssets,
      single: widget.previewImageAsset,
    );
    final specRows = <({String label, String value})>[
      (
        label: 'Dimensions (sq ft)',
        value: '${areaSqft.toStringAsFixed(2)} sq ft',
      ),
      (
        label: 'Length × Height',
        value: '${widget.lengthText} × ${widget.heightText}',
      ),
      (label: 'Pillar Option', value: widget.pillarOption),
      (label: 'Automatic Gate', value: widget.automaticGate ? 'Yes' : 'No'),
      (label: 'Type', value: flowLabel),
    ];

    await homeOwnerShareEstimatePdf(
      context,
      filename: '${title.replaceAll(' ', '_')}_estimate.pdf',
      buildPdf: () => HomeOwnerEstimatePdfBuilder.buildSingle(
        flowTitle: '$flowLabel Estimate',
        estimateTitle: title,
        specRows: specRows,
        estimatedAmountPkr: total,
        selectionFieldLabel: 'Type',
        selectionLabel: flowLabel,
        productId: widget.productId,
        inspirationDesignId: widget.inspirationDesignId,
        productDescription: widget.productDescription,
        productTitle: flowLabel,
        drawingWidthText: widget.lengthText,
        drawingHeightText: widget.heightText,
        previewImageAssets: imageUris,
        fallbackPreviewAsset:
            widget.previewImageAsset ?? _fallbackPreviewImageAsset,
      ),
    );
  }

  Future<void> _postInMarketplace() async {
    if (_marketplacePosted) return;
    if (!_ensureRateReadyForActions()) return;
    await _saveEstimateToFirebaseAndLocal();

    final flowLabel = widget.flowLabel ?? 'Main Gate';
    final title = widget.estimateName.trim().isEmpty
        ? flowLabel
        : widget.estimateName.trim();
    final length = _parseDimension(widget.lengthText);
    final height = _parseDimension(widget.heightText);
    final areaSqft = length * height;
    final ratePerSqft = _ratePerSqft;
    final automationAddOn = widget.automaticGate ? _automationFixedPricePkr : 0;
    final total = (areaSqft * ratePerSqft) + automationAddOn;

    try {
      await MarketplaceBidService().postBidProject(
        scope: 'main_gate',
        projectTitle: title,
        designId: _designId,
        estimatedAmountByApp: total.round(),
        estimatePayload: {
          'flowLabel': flowLabel,
          'lengthText': widget.lengthText,
          'heightText': widget.heightText,
          'pillarOption': widget.pillarOption,
          'automaticGate': widget.automaticGate,
          'areaSqFt': areaSqft,
          'ratePerSqFt': ratePerSqft,
          'automationPriceFixedPkr': automationAddOn,
          'pricingSource': _rateSource.name,
          'folderIconId': widget.folderIconId,
          if (_usedProductOrGalleryRate()) 'usedGalleryMaterialRate': true,
          ...homeOwnerMarketplacePreviewPayloadFields(
            homeOwnerCoalesceSummaryImageUris(
              previewImageAssets: widget.previewImageAssets,
              single: widget.previewImageAsset,
            ),
          ),
        },
      );
      HomeownerEstimateFeatureAccess.saveProject(
        designId: _designId,
        title: title,
        windowsText: 'Main gate',
      );
      await const SavedEstimateCloudService().notifyProjectPosted(
        designId: _designId,
        title: title,
        screenName: 'HomeOwnerMainGateEstimatePage',
      );
      if (!mounted) return;
      setState(() => _marketplacePosted = true);
      await AppSuccessFeedback.show(context, 'Posted in marketplace.');
      if (!mounted) return;
      AppRouter.go(context, AppRouter.homeOwnerProjects);
    } catch (e, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'estimates',
        route: 'HomeOwnerMainGateEstimatePage',
        operation: 'postMarketplaceProject',
        durationMs: 0,
        error: e,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'designId': _designId,
          'title': title,
          'scope': 'main_gate',
        },
      );
      if (!mounted) return;
      await AppMessagePopup.show(
        context,
        message: 'Failed to post: $e',
        isError: true,
      );
    }
  }
}
