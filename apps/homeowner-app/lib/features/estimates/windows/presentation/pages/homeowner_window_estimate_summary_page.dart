import 'package:app/app/router/app_router.dart';
import 'package:app/shared/models/homeowner_auth_access.dart';
import 'package:app/features/auth/presentation/navigation/homeowner_auth_gate.dart';
import 'package:app/shared/widgets/embedded_svg_picture.dart';
import 'package:app/shared/widgets/estimate_folder_icons.dart';
import 'package:app/features/notifications/domain/entities/homeowner_notification_payload.dart';
import 'package:app/features/estimates/windows/presentation/support/window_estimate_new_tab_seed.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_pdf_builder.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_pdf_share.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/utils/app_debug_log.dart';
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
import 'package:app/features/estimates/shared/data/services/material_pricing_service.dart';
import 'package:app/features/estimates/shared/data/services/window_estimate_material_pricing.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// **Summary** step of the window estimate flow (per tab). New tabs are seeded from the
/// active window’s Dims placeholders, then run **Dims → Window style → Gallery → Summary** again.
class HomeOwnerWindowEstimateSummaryPage extends StatefulWidget {
  const HomeOwnerWindowEstimateSummaryPage({
    super.key,
    required this.designId,
    required this.title,
    this.windowEstimates,
    this.previewImageAsset,
    this.previewImageAssets,
    this.materialType = 'UPVC',
    this.managementMode = false,
    this.folderIconId = EstimateFolderIcons.defaultId,
    this.initialSelectedWindowIndex,
    this.viewingSavedEstimate = false,
    this.savedEstimateFirestoreDocId,
  });

  final String designId;
  final String title;
  final List<dynamic>? windowEstimates;
  final String? previewImageAsset;
  final List<String>? previewImageAssets;
  final String materialType;
  final bool managementMode;
  final String folderIconId;

  /// When set (e.g. after inspiration), summary opens on this window tab.
  final int? initialSelectedWindowIndex;

  /// Opened from My Estimates (Edit / Delete / Download & Share).
  final bool viewingSavedEstimate;

  /// Firestore `saved_estimates` document id when opened from the cloud list.
  final String? savedEstimateFirestoreDocId;

  @override
  State<HomeOwnerWindowEstimateSummaryPage> createState() =>
      _HomeOwnerWindowEstimateSummaryPageState();
}

class _HomeOwnerWindowEstimateSummaryPageState
    extends State<HomeOwnerWindowEstimateSummaryPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static final _pkrEstimateFormat = NumberFormat('#,##0.00', 'en_PK');

  static const _fallbackPreviewAsset =
      'assets/images/window_estimate_preview.png';

  static const _savedEditBg = Color(0xFFFFFFFF);
  static const _savedEditBorder = Color(0xFFE0E0E0);
  static const _savedEditFg = Color(0xFF000000);
  static const _savedDeleteBg = Color(0xFFD81B43);
  static const _savedDeleteFg = Color(0xFFFFFFFF);

  int _selectedWindowIndex = 0;
  bool _didInit = false;

  /// Expands estimated-price list to every company / uPVC origin from admin pricing.
  bool _showAllCompanyPrices = false;
  bool _marketplacePosted = false;
  List<String> _windowNames = const ['Window 1', 'Window 2', 'Window 3'];
  List<Map<String, dynamic>> _windowEstimatesData = const [];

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
    if (!_didInit) {
      _didInit = true;
      final estimates = widget.windowEstimates;
      if (estimates != null && estimates.isNotEmpty) {
        final storedEstimates = <Map<String, dynamic>>[];
        final labels = <String>[];
        for (int i = 0; i < estimates.length; i++) {
          final entry = estimates[i];
          if (entry is Map<String, dynamic>) {
            final m = Map<String, dynamic>.from(entry);
            normalizeWindowEstimateGeorgianFields(m);
            storedEstimates.add(m);
            final raw = (entry['window_name'] ?? '').toString().trim();
            labels.add(raw.isEmpty ? 'Window ${i + 1}' : raw);
          }
        }
        if (labels.isNotEmpty) {
          _windowNames = labels;
          _windowEstimatesData = storedEstimates;
          final initial = widget.initialSelectedWindowIndex;
          if (initial != null) {
            _selectedWindowIndex = initial.clamp(0, labels.length - 1);
          }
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
    final fromList = widget.previewImageAssets;
    if (fromList != null) {
      for (final u in fromList) {
        if (u.isNotEmpty && !u.startsWith('http')) {
          precacheImage(AssetImage(u), context);
        }
      }
    }
    final previewAsset = widget.previewImageAsset ?? _fallbackPreviewAsset;
    if (!previewAsset.startsWith('http')) {
      precacheImage(AssetImage(previewAsset), context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkBackground
          : const Color(0xFFF0F5F3),
      statusBarForegroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black,
      builder: (context, data) {
        return Stack(
          children: [
            // Tight box so the scrollable always gets a bounded viewport; and so
            // `Column` children (especially preview `Stack` + `AspectRatio`) get correct
            // constraints — `StackFit.expand` under an unbounded-height `Column` can
            // collapse to 0px on some devices.
            Positioned.fill(
              child: SingleChildScrollView(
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
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: HomeOwnerBottomNav(
                data: data,
                activeTab: widget.managementMode
                    ? HomeOwnerNavTab.saved
                    : HomeOwnerNavTab.home,
                disableActiveState: !widget.managementMode,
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

  Widget _buildTopBar(ResponsivePageData data) {
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: 'Window Estimate',
      onBack: () => Navigator.of(context).pop(),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final label = _windowNames[index].trim().isEmpty
        ? 'Window ${index + 1}'
        : _windowNames[index].trim();
    final canRemove = _windowNames.length > 1;
    final r = data.sr(14);
    return SizedBox(
      width: data.sx(95.33).clamp(92.0, 102.0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          InkWell(
            onTap: () => _onWindowTabTap(index),
            borderRadius: BorderRadius.circular(r),
            child: Container(
              decoration: BoxDecoration(
                gradient: selected ? AppColors.primaryGrGradient : null,
                color: selected
                    ? null
                    : (isDark ? AppColors.darkSurface : Colors.white)
                          .withValues(alpha: isDark ? 0.96 : 0.72),
                borderRadius: BorderRadius.circular(r),
                border: Border.all(
                  color: selected
                      ? Colors.transparent
                      : (isDark ? AppColors.darkBorder : Colors.white)
                            .withValues(alpha: isDark ? 1 : 0.6),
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
                  padding: EdgeInsets.fromLTRB(
                    data.sx(6),
                    canRemove ? data.sy(8) : data.sy(6),
                    data.sx(6),
                    data.sy(6),
                  ),
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected
                          ? Colors.white
                          : (isDark
                                ? AppColors.darkText
                                : const Color(0xFF4A5565)),
                      fontSize: data.sp(12).clamp(11.0, 12.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (canRemove)
            Positioned(
              top: 2,
              right: 2,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _removeWindowFolder(index),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: data.sr(18).clamp(16.0, 20.0),
                    height: data.sr(18).clamp(16.0, 20.0),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.95)
                          : const Color(0xFFE5E7EB),
                      shape: BoxShape.circle,
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 2,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.remove,
                      size: data.sr(12).clamp(10.0, 12.0),
                      color: selected
                          ? const Color(0xFF2D6A4A)
                          : const Color(0xFF4A5565),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAddWindowTab(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: data.sx(95.33).clamp(92.0, 102.0),
      child: InkWell(
        onTap: _addWindowFolder,
        borderRadius: BorderRadius.circular(data.sr(14)),
        child: Container(
          decoration: BoxDecoration(
            color: (isDark ? AppColors.darkSurface : Colors.white).withValues(
              alpha: isDark ? 0.96 : 0.72,
            ),
            borderRadius: BorderRadius.circular(data.sr(14)),
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder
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
                  color: isDark ? AppColors.darkText : const Color(0xFF4A5565),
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

  /// Existing window tabs only switch the summary preview (image, name, final specs).
  /// New windows are added via the **+** tab → [_addWindowFolder] → Dims → type → gallery.
  void _onWindowTabTap(int index) {
    setState(() {
      _selectedWindowIndex = index.clamp(0, _windowNames.length - 1);
      _showAllCompanyPrices = false;
    });
  }

  void _removeWindowFolder(int index) {
    if (index < 0 || index >= _windowNames.length) return;
    if (_windowNames.length <= 1) return;
    setState(() {
      _windowNames = List<String>.from(_windowNames)..removeAt(index);
      _windowEstimatesData = List<Map<String, dynamic>>.from(
        _windowEstimatesData,
      );
      if (index < _windowEstimatesData.length) {
        _windowEstimatesData.removeAt(index);
      }
      while (_windowEstimatesData.length < _windowNames.length) {
        _windowEstimatesData.add(_emptyWindowEstimate());
      }
      while (_windowEstimatesData.length > _windowNames.length) {
        _windowEstimatesData.removeLast();
      }
      _showAllCompanyPrices = false;
      if (_selectedWindowIndex > index) {
        _selectedWindowIndex -= 1;
      } else if (index == _selectedWindowIndex) {
        _selectedWindowIndex = index.clamp(0, _windowNames.length - 1);
      }
    });
  }

  Future<void> _openDetailsForWindow(int index) async {
    if (!mounted) return;
    setState(() {
      _selectedWindowIndex = index;
      _showAllCompanyPrices = false;
      final synced = List<Map<String, dynamic>>.from(_windowEstimatesData);
      while (synced.length < _windowNames.length) {
        synced.add(_emptyWindowEstimate());
      }
      _windowEstimatesData = synced;
    });
    final estimates = List<Map<String, dynamic>>.from(
      _windowEstimatesData.map((e) => Map<String, dynamic>.from(e)),
    );
    if (estimates.isEmpty) return;
    final safeIndex = index.clamp(0, estimates.length - 1);
    final args = <String, dynamic>{
      'windowCount': estimates.length,
      'windowEstimates': estimates,
      'selectedWindowIndex': safeIndex,
      'materialType': widget.materialType,
      // After Dims, continue Window type → Inspiration gallery → Summary (not pop straight to summary).
      'dimsBridgeToType': true,
      'estimateName': widget.title,
      'folderIconId': widget.folderIconId,
    };
    final row = estimates[safeIndex];
    final c = (row['company'] ?? '').toString().trim();
    if (c.isNotEmpty) {
      args['company'] = c;
    } else {
      final fc = (estimates.first['company'] ?? '').toString().trim();
      if (fc.isNotEmpty) args['company'] = fc;
    }
    final mo = (row['material_origin'] ?? '').toString().trim();
    if (mo.isNotEmpty) {
      args['materialOrigin'] = mo;
    } else {
      final fmo = (estimates.first['material_origin'] ?? '').toString().trim();
      if (fmo.isNotEmpty) args['materialOrigin'] = fmo;
    }
    final result = await Navigator.of(
      context,
    ).pushNamed(AppRouter.homeOwnerWindowEstimateDetails, arguments: args);
    if (!mounted) return;
    if (result is Map) {
      final raw = result['windowEstimates'];
      if (raw is List) {
        _mergeWindowEstimatesFromDetails(raw);
      }
      if (result['bridgeToWindowType'] == true) {
        await _pushWindowTypeAfterDimsFromSummary(
          continueWindowIndex: safeIndex,
        );
      }
    }
  }

  Future<void> _pushWindowTypeAfterDimsFromSummary({
    required int continueWindowIndex,
  }) async {
    if (!mounted) return;
    final estimates = List<Map<String, dynamic>>.from(
      _windowEstimatesData.map((e) => Map<String, dynamic>.from(e)),
    );
    if (estimates.isEmpty) return;
    final idx = continueWindowIndex.clamp(0, estimates.length - 1);
    final args = <String, dynamic>{
      'windowEstimates': estimates,
      'materialType': widget.materialType,
      'estimateName': widget.title,
      'selectedWindowIndex': idx,
      'folderIconId': widget.folderIconId,
    };
    final row = estimates[idx];
    final c = (row['company'] ?? '').toString().trim();
    if (c.isNotEmpty) {
      args['company'] = c;
    } else {
      final fc = (estimates.first['company'] ?? '').toString().trim();
      if (fc.isNotEmpty) args['company'] = fc;
    }
    final mo = (row['material_origin'] ?? '').toString().trim();
    if (mo.isNotEmpty) {
      args['materialOrigin'] = mo;
    } else {
      final fmo = (estimates.first['material_origin'] ?? '').toString().trim();
      if (fmo.isNotEmpty) args['materialOrigin'] = fmo;
    }
    await Navigator.of(
      context,
    ).pushNamed(AppRouter.homeOwnerWindowEstimateType, arguments: args);
  }

  void _mergeWindowEstimatesFromDetails(List<dynamic> list) {
    setState(() {
      final newData = List<Map<String, dynamic>>.from(_windowEstimatesData);
      final newNames = List<String>.from(_windowNames);
      for (var i = 0; i < list.length; i++) {
        final incoming = list[i];
        if (incoming is! Map) continue;
        final patch = Map<String, dynamic>.from(incoming);
        while (newData.length <= i) {
          newData.add(_emptyWindowEstimate());
          newNames.add('Window ${newData.length}');
        }
        final old = Map<String, dynamic>.from(newData[i]);
        old.addAll(patch);
        normalizeWindowEstimateGeorgianFields(old);
        newData[i] = old;
        final wn = (old['window_name'] ?? '').toString().trim();
        if (wn.isNotEmpty) newNames[i] = wn;
      }
      _windowEstimatesData = newData;
      _windowNames = newNames;
    });
  }

  String _formatEstimatePkr(double value) {
    return 'PKR ${_pkrEstimateFormat.format(value)}';
  }

  String _openingTypeLabel(Map<String, dynamic> w) {
    final k = WindowEstimateMaterialPricing.openingKind(w);
    return switch (k) {
      'hinged' => 'Hinged',
      'fixed' => 'Fixed',
      _ => 'Sliding',
    };
  }

  /// Summary-friendly glass wording (stored values may use "Tampered").
  String _glassTypeSummaryDisplay(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return '—';
    final lower = t.toLowerCase();
    if (lower.contains('non') && lower.contains('tamper')) {
      return 'Non-tempered';
    }
    if (lower.contains('tamper') || lower == 'tempered') return 'Tempered';
    return t;
  }

  /// Sum of each window’s floor area (width × height in ft²) for the summary header.
  String _totalDimensionsLabelForAllWindows() {
    var total = 0.0;
    final n = _windowNames.length;
    for (var i = 0; i < n; i++) {
      final est = i < _windowEstimatesData.length
          ? _windowEstimatesData[i]
          : <String, dynamic>{};
      total += WindowEstimateMaterialPricing.areaSqFt(est);
    }
    if (total <= 0) return '—';
    if ((total - total.round()).abs() < 0.0001) {
      return '${total.round()} sq ft';
    }
    return '${total.toStringAsFixed(2)} sq ft';
  }

  void _addWindowFolder() {
    setState(() {
      final refIdx = _windowEstimatesData.isEmpty
          ? 0
          : _selectedWindowIndex.clamp(0, _windowEstimatesData.length - 1);
      final newRow = _windowEstimatesData.isEmpty
          ? Map<String, dynamic>.from(defaultEmptyWindowEstimateRow())
          : seedNewWindowRowFromReference(_windowEstimatesData[refIdx]);
      final nextIndex = _windowNames.length;
      _windowNames = List<String>.from(_windowNames)
        ..add('Window ${nextIndex + 1}');
      _windowEstimatesData = List<Map<String, dynamic>>.from(
        _windowEstimatesData,
      )..add(newRow);
      _selectedWindowIndex = nextIndex;
      _showAllCompanyPrices = false;
    });
    _openDetailsForWindow(_selectedWindowIndex);
  }

  Map<String, dynamic> _emptyWindowEstimate() =>
      Map<String, dynamic>.from(defaultEmptyWindowEstimateRow());

  List<String> _previewUrisForWindow(int index) {
    final est = index < _windowEstimatesData.length
        ? _windowEstimatesData[index]
        : <String, dynamic>{};
    final uris = <String>[];
    void add(String raw) {
      final t = raw.trim();
      if (t.isEmpty || uris.contains(t)) return;
      uris.add(t);
    }

    add((est['preview_image_url'] ?? '').toString());
    if (uris.isEmpty) {
      final fromRoute = widget.previewImageAssets;
      if (fromRoute != null && fromRoute.isNotEmpty) {
        for (final u in fromRoute) {
          add(u);
        }
      } else {
        for (final u in homeOwnerCoalesceSummaryImageUris(
          previewImageAssets: null,
          single: widget.previewImageAsset,
        )) {
          add(u);
        }
      }
    }
    return uris;
  }

  List<List<String>> _previewUrisByWindow() {
    return [
      for (var i = 0; i < _windowNames.length; i++) _previewUrisForWindow(i),
    ];
  }

  List<String> _summaryCardPreviewUris() {
    final n = _windowNames.length;
    final i = n == 0 ? 0 : _selectedWindowIndex.clamp(0, n - 1);
    return _previewUrisForWindow(i);
  }

  Widget _buildPreviewCard(ResponsivePageData data) {
    final n = _windowNames.length;
    final i = n == 0 ? 0 : _selectedWindowIndex.clamp(0, n - 1);
    final selectedWindowName = n == 0
        ? 'Window 1'
        : (_windowNames[i].trim().isEmpty
              ? 'Window ${i + 1}'
              : _windowNames[i].trim());
    // [LayoutBuilder] + fixed square height: under a [SingleChildScrollView] the column
    // has an unbounded max height; a bare [Stack]/[AspectRatio] can resolve to 0
    // height on some devices, hiding the image and everything below the fold in the scroll.
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        if (!w.isFinite || w <= 0) {
          return const SizedBox.shrink();
        }
        return Container(
          width: double.infinity,
          height: w,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(data.sr(25)),
            border: Border.all(color: const Color(0xFF4C8F70)),
            boxShadow: AppColors.summaryPreviewCardShadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              HomeOwnerSummaryProductImagePreview(
                data: data,
                imageUris: _summaryCardPreviewUris(),
                fallbackAsset: _fallbackPreviewAsset,
                title: widget.title,
                showOuterFrame: false,
              ),
              Positioned(
                left: homeOwnerTabletInset(data),
                top: data.sy(14),
                right: homeOwnerTabletInset(data),
                child: Text(
                  selectedWindowName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: data.sp(16).clamp(14.0, 18.0),
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    shadows: const [
                      Shadow(
                        offset: Offset(0, 1),
                        blurRadius: 8,
                        color: Color(0xB0000000),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEstimatedPriceCard(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGrGradient,
        borderRadius: BorderRadius.circular(data.sr(25)),
        boxShadow: AppColors.summaryPrimaryCardShadow,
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
                  horizontal: data.sx(24),
                  vertical: data.sy(8),
                ),
                decoration: BoxDecoration(
                  color: AppColors.windowEstimateEstimatedPill,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Estimated',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: data.sp(12).clamp(10.0, 12.0),
                    fontWeight: FontWeight.w500,
                    height: 1.0,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: data.sy(16)),
          StreamBuilder<MaterialPricingDoc>(
            stream: MaterialPricingService.watch(),
            builder: (context, snap) {
              final doc = snap.data ?? MaterialPricingDoc.defaults();
              final allRows =
                  WindowEstimateMaterialPricing.allBrandTotalsAcrossWindows(
                    doc: doc,
                    materialType: widget.materialType,
                    windowEstimates: _windowEstimatesData,
                  );
              final previewRows = allRows.take(3).toList();
              final extraRows = allRows.length > 3
                  ? allRows.sublist(3)
                  : const <({String label, double total})>[];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < previewRows.length; i++) ...[
                        if (i > 0) SizedBox(height: data.sy(10)),
                        _priceTile(
                          data,
                          name: previewRows[i].label,
                          amount: _formatEstimatePkr(previewRows[i].total),
                        ),
                      ],
                    ],
                  ),
                  if (extraRows.isNotEmpty) ...[
                    SizedBox(height: data.sy(10)),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeInOut,
                      alignment: Alignment.topCenter,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_showAllCompanyPrices) ...[
                            for (int j = 0; j < extraRows.length; j++) ...[
                              if (j > 0) SizedBox(height: data.sy(10)),
                              _priceTile(
                                data,
                                name: extraRows[j].label,
                                amount: _formatEstimatePkr(extraRows[j].total),
                              ),
                            ],
                            SizedBox(height: data.sy(10)),
                          ],
                          Center(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(data.sr(14)),
                              onTap: () => setState(
                                () => _showAllCompanyPrices =
                                    !_showAllCompanyPrices,
                              ),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: data.sx(8),
                                  vertical: data.sy(6),
                                ),
                                child: AnimatedRotation(
                                  turns: _showAllCompanyPrices ? 0.5 : 0,
                                  duration: const Duration(milliseconds: 220),
                                  child: Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: Colors.white.withValues(alpha: 0.95),
                                    size: data.sr(22),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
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

    List<Widget> perWindowSpecRows(Map<String, dynamic> est) {
      final gaugeLabel = WindowEstimateMaterialPricing.gaugeOrPlaceholder(
        est,
        widget.materialType,
      );
      final frameColor = WindowEstimateMaterialPricing.frameColorLabel(
        est,
        widget.materialType,
      );
      final glassColorLabel = WindowEstimateMaterialPricing.glassColorLabel(
        est,
      );
      final glazingLabel = WindowEstimateMaterialPricing.glazingLabel(est);
      final panels = '${WindowEstimateMaterialPricing.panelCount(est)}';
      final meshYes = WindowEstimateMaterialPricing.hasMesh(est);
      final georgian = WindowEstimateMaterialPricing.georgianBarLabel(est);
      final frameW = (est['frame_width'] ?? '—').toString().trim();
      final glassTypeRaw = (est['glass_type'] ?? '—').toString().trim();
      final glassThick = (est['glass_thickness'] ?? '—').toString().trim();
      final windowTypeLabel = _openingTypeLabel(est);

      return [
        infoRow('Gauge', gaugeLabel, 'Window Color', frameColor),
        SizedBox(height: data.sy(10)),
        infoRow('Glazing Type', glazingLabel, 'Glass Color', glassColorLabel),
        SizedBox(height: data.sy(10)),
        infoRow(
          'Frame Width',
          frameW.isEmpty ? '—' : frameW,
          'Window Type',
          windowTypeLabel,
        ),
        SizedBox(height: data.sy(10)),
        infoRow(
          'Glass Type',
          glassTypeRaw.isEmpty ? '—' : _glassTypeSummaryDisplay(glassTypeRaw),
          'Glass Thickness',
          glassThick.isEmpty ? '—' : glassThick,
        ),
        SizedBox(height: data.sy(10)),
        infoRow('Mesh', meshYes ? 'Yes' : 'No', 'Panels', panels),
        SizedBox(height: data.sy(10)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _specItem(data, title: 'Georgian Bar', value: georgian),
            ),
          ],
        ),
      ];
    }

    final n = _windowNames.length;
    final children = <Widget>[
      Text(
        'Final Specifications',
        style: TextStyle(
          color: Colors.white,
          fontSize: data.sp(16).clamp(14.0, 16.0),
          fontWeight: FontWeight.w600,
        ),
      ),
      SizedBox(height: data.sy(12)),
      Container(height: 1, color: Colors.white.withValues(alpha: 0.45)),
      SizedBox(height: data.sy(10)),
      infoRow(
        'Dimensions',
        _totalDimensionsLabelForAllWindows(),
        'Material',
        widget.materialType,
      ),
      SizedBox(height: data.sy(10)),
      Container(height: 1, color: Colors.white.withValues(alpha: 0.45)),
      SizedBox(height: data.sy(10)),
    ];

    for (var i = 0; i < n; i++) {
      final est = i < _windowEstimatesData.length
          ? _windowEstimatesData[i]
          : <String, dynamic>{};
      final label = i < _windowNames.length
          ? _windowNames[i].trim()
          : 'Window ${i + 1}';
      final windowTitle = label.isEmpty ? 'Window ${i + 1}' : label;
      if (i > 0) {
        children.addAll([
          SizedBox(height: data.sy(12)),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.45)),
          SizedBox(height: data.sy(12)),
        ]);
      }
      children.add(
        SizedBox(
          width: double.infinity,
          child: Text(
            windowTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: data.sp(15).clamp(13.0, 15.0),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
      children.add(SizedBox(height: data.sy(10)));
      children.addAll(perWindowSpecRows(est));
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        homeOwnerTabletInset(data),
        data.sy(14),
        homeOwnerTabletInset(data),
        data.sy(14),
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(data.sr(16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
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
                  backgroundColor: Colors.white,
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

  Future<void> _saveToFirebaseAndLocal({bool triggerGlow = true}) async {
    HomeownerEstimateFeatureAccess.saveEstimate(
      designId: widget.designId,
      title: widget.title,
      folderIconId: widget.folderIconId,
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
              'folderIconId': widget.folderIconId,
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
          kHomeownerNotificationActionKey: homeownerNotificationActionValue(
            HomeownerNotificationAction.estimateSaved,
          ),
          'savedEstimateDocId': docId,
          'designId': widget.designId,
        });
      } catch (e, stackTrace) {
        await reportAppError(
          screenName: 'HomeOwnerWindowEstimateSummaryPage',
          operation: 'saveEstimateToFirestore',
          errorCategory: 'SavedEstimateWriteError',
          message: 'Window estimate save failed',
          error: e,
          stackTrace: stackTrace,
          severity: ErrorSeverity.high,
          context: {
            'windowCount': _windowNames.length,
            'materialType': widget.materialType,
          },
        );
        appDebugLog('Firebase save error: $e');
      }
    }
  }

  HomeownerAuthIntent _currentAuthIntent({String? message}) {
    return HomeownerAuthIntent(
      routeName: AppRouter.homeOwnerWindowEstimateSummary,
      fallbackRouteName: AppRouter.homeOwnerInterface,
      message: message,
      routeArguments: {
        'designId': widget.designId,
        'title': widget.title,
        'windowEstimates': _windowEstimatesData,
        if (widget.previewImageAsset != null)
          'previewImageAsset': widget.previewImageAsset,
        if (widget.previewImageAssets != null)
          'previewImageAssets': widget.previewImageAssets,
        'materialType': widget.materialType,
        'folderIconId': widget.folderIconId,
        if (_selectedWindowIndex >= 0)
          'selectedWindowIndex': _selectedWindowIndex,
        if (widget.viewingSavedEstimate) 'viewingSavedEstimate': true,
        if (widget.savedEstimateFirestoreDocId != null)
          'savedEstimateFirestoreDocId': widget.savedEstimateFirestoreDocId,
      },
    );
  }

  Future<void> _saveEstimate() async {
    if (!HomeownerAuthGate.isAuthenticated) {
      await HomeownerAuthGate.requireAuth(
        context,
        intent: _currentAuthIntent(
          message:
              'Enter your phone number to save estimates to your homeowner account.',
        ),
        message:
            'Enter your phone number to save estimates to your homeowner account.',
      );
      return;
    }
    await _saveToFirebaseAndLocal();
    if (!mounted) return;
    await AppSuccessFeedback.show(context, 'Estimate saved successfully.');
  }

  Future<void> _downloadAndShare() async {
    await homeOwnerShareEstimatePdf(
      context,
      filename: '${widget.title.replaceAll(' ', '_')}_estimate.pdf',
      buildPdf: () => HomeOwnerEstimatePdfBuilder.build(
        estimateTitle: widget.title,
        materialType: widget.materialType,
        windowNames: _windowNames,
        windowEstimates: _windowEstimatesData,
        fallbackPreviewAsset: widget.previewImageAsset,
        routePreviewImageAssets: widget.previewImageAssets,
        perWindowImageUriHints: _previewUrisByWindow(),
      ),
    );
  }

  /// Same budget rule as marketplace summary / [HomeOwnerMarketplaceWindowsBidCard].
  Future<int> _windowsMarketplaceBudgetPkr() async {
    final snap = await FirebaseFirestore.instance
        .collection('app_config')
        .doc('material_pricing')
        .get();
    final doc = MaterialPricingDoc.fromFirestore(snap.data());
    final brandKey = WindowEstimateMaterialPricing.selectedBrandKeyForWindows(
      widget.materialType,
      _windowEstimatesData,
    );
    if (brandKey != null && _windowEstimatesData.isNotEmpty) {
      final total =
          WindowEstimateMaterialPricing.totalPkrAcrossWindowsForBrandKey(
            doc: doc,
            materialType: widget.materialType,
            windowEstimates: _windowEstimatesData,
            brandKey: brandKey,
          );
      if (total > 0) return total.round();
    }
    var sum = 0.0;
    for (final e in _windowEstimatesData) {
      final t = e['total'];
      if (t is num) sum += t.toDouble();
    }
    return sum.round();
  }

  Future<void> _postInMarketplace() async {
    if (_marketplacePosted) return;
    if (!HomeownerAuthGate.isAuthenticated) {
      await HomeownerAuthGate.requireAuth(
        context,
        intent: _currentAuthIntent(
          message:
              'Enter your phone number to post this estimate in the marketplace.',
        ),
        message:
            'Enter your phone number to post this estimate in the marketplace.',
      );
      return;
    }
    await _saveToFirebaseAndLocal(triggerGlow: false);

    try {
      final budgetPkr = await _windowsMarketplaceBudgetPkr();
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
        scope: 'windows',
        projectTitle: widget.title,
        designId: widget.designId,
        estimatedAmountByApp: budgetPkr,
        estimatePayload: {
          'materialType': widget.materialType,
          'windowNames': _windowNames,
          'windowEstimates': _windowEstimatesData,
          'folderIconId': widget.folderIconId,
          ...homeOwnerMarketplacePreviewPayloadFields(
            homeOwnerCoalesceSummaryImageUris(
              previewImageAssets: widget.previewImageAssets,
              single: widget.previewImageAsset,
            ),
          ),
        },
      );
      HomeownerEstimateFeatureAccess.saveProject(
        designId: widget.designId,
        title: widget.title,
        windowsText: '${_windowNames.length} windows',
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
        } catch (e, stackTrace) {
          await reportAppError(
            screenName: 'HomeOwnerWindowEstimateSummaryPage',
            operation: 'postMarketplaceNotification',
            errorCategory: 'MarketplaceNotificationWriteError',
            message: 'Marketplace post notification write failed',
            error: e,
            stackTrace: stackTrace,
            severity: ErrorSeverity.medium,
          );
          appDebugLog('Firebase notification error: $e');
        }
      }
      if (!mounted) return;
      setState(() => _marketplacePosted = true);
      await AppSuccessFeedback.show(context, 'Posted in marketplace.');
    } catch (e, stackTrace) {
      await reportAppError(
        screenName: 'HomeOwnerWindowEstimateSummaryPage',
        operation: 'postEstimateInMarketplace',
        errorCategory: 'MarketplaceBidPostError',
        message: 'Window estimate marketplace post failed',
        error: e,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
        context: {
          'windowCount': _windowNames.length,
          'materialType': widget.materialType,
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

  void _editSavedEstimate() => _editEstimate();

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
    } catch (e, stackTrace) {
      await reportAppError(
        screenName: 'HomeOwnerWindowEstimateSummaryPage',
        operation: 'deleteSavedEstimateFromFirestore',
        errorCategory: 'SavedEstimateDeleteError',
        message: 'Saved estimate cloud delete failed',
        error: e,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
      );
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

  Future<void> _deleteEstimate() async {
    final deleted = HomeownerEstimateFeatureAccess.deleteEstimate(
      widget.designId,
    );
    if (!mounted) return;
    if (deleted) {
      await AppSuccessFeedback.show(context, 'Estimate deleted.');
    } else {
      await AppMessagePopup.show(
        context,
        message: 'Estimate not found in saved list.',
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }
}
