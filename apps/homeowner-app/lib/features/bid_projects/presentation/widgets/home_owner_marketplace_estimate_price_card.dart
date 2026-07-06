import 'package:app/features/estimates/shared/domain/support/upvc_material_origin_options.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/estimates/shared/data/services/material_pricing_service.dart';
import 'package:app/features/estimates/shared/data/services/window_estimate_material_pricing.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/summary/home_owner_full_screen_image_gallery.dart';
import 'package:app/shared/widgets/summary/home_owner_summary_image_tile.dart';
import 'package:app/shared/widgets/summary/home_owner_summary_image_uris.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Green “Estimated Price” panel matching estimate summary pages (grills, gate,
/// aluminum, windows), built from [bid_projects] `scope`, `estimatePayload`, and
/// `estimatedAmountByApp`.
class HomeOwnerMarketplaceEstimatePriceCard extends StatelessWidget {
  const HomeOwnerMarketplaceEstimatePriceCard({
    super.key,
    required this.data,
    required this.scope,
    required this.estimatePayload,
    required this.estimatedAmountByApp,
    this.designId,
    this.homeownerId,
  });

  final ResponsivePageData data;
  final String scope;
  final Map<String, dynamic> estimatePayload;
  final int estimatedAmountByApp;
  final String? designId;
  final String? homeownerId;

  static final _pkr = NumberFormat('#,##0.00');

  double _parseDim(String? raw) {
    final normalized = (raw ?? '').replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(normalized) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    if (scope == 'windows') {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          data.sx(21),
          data.sy(10),
          data.sx(21),
          data.sy(28),
        ),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGrGradient,
          borderRadius: BorderRadius.circular(data.sr(25)),
          boxShadow: AppColors.summaryPrimaryCardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HomeOwnerMarketplaceProductImagesCollapsible(
              data: data,
              estimatePayload: estimatePayload,
              designId: designId,
              homeownerId: homeownerId,
            ),
            SizedBox(height: data.sy(8)),
            _estimatedPriceHeader(data),
            SizedBox(height: data.sy(12)),
            HomeOwnerMarketplaceWindowsBidCard(
              data: data,
              estimatePayload: estimatePayload,
              budgetPkr: estimatedAmountByApp,
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(21),
        data.sy(10),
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
          HomeOwnerMarketplaceProductImagesCollapsible(
            data: data,
            estimatePayload: estimatePayload,
            designId: designId,
            homeownerId: homeownerId,
          ),
          SizedBox(height: data.sy(8)),
          _estimatedPriceHeader(data),
          SizedBox(height: data.sy(12)),
          _buildDetailSection(),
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
                  Text(
                    'PKR. ${_pkr.format(estimatedAmountByApp.toDouble())}',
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
          _footerDisclaimer(data),
        ],
      ),
    );
  }

  Widget _estimatedPriceHeader(ResponsivePageData data) {
    return Row(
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
    );
  }

  Widget _buildDetailSection() {
    switch (scope) {
      case 'railings_grills':
      case 'safety_grills':
        return _grillsOrGateInner(isMainGate: false);
      case 'main_gate':
        return _grillsOrGateInner(isMainGate: true);
      case 'ceilings':
        return _grillsOrGateInner(isMainGate: false);
      case 'wardrobe_panels_aluminum':
        return _aluminumInner();
      case 'windows':
        return const SizedBox.shrink();
      default:
        return _fallbackInner();
    }
  }

  Widget _grillsOrGateInner({required bool isMainGate}) {
    final lt = estimatePayload['lengthText']?.toString() ?? '';
    final ht = estimatePayload['heightText']?.toString() ?? '';
    final len = _parseDim(lt);
    final h = _parseDim(ht);
    final area = len * h;
    final dimLabel = lt.isNotEmpty || ht.isNotEmpty
        ? 'Dimensions (${lt.isNotEmpty ? lt : '—'} × ${ht.isNotEmpty ? ht : '—'})'
        : 'Dimensions';
    final rows = <Widget>[
      _priceRow(data, dimLabel, '${area.toStringAsFixed(2)} sq. ft.'),
    ];
    if (isMainGate) {
      final pillar = estimatePayload['pillarOption']?.toString().trim();
      rows.add(SizedBox(height: data.sy(8)));
      rows.add(
        _priceRow(
          data,
          'Pillar Option',
          (pillar != null && pillar.isNotEmpty) ? pillar : '—',
        ),
      );
    }
    return _innerBox(data, rows);
  }

  Widget _aluminumInner() {
    final lt = estimatePayload['lengthText']?.toString() ?? '';
    final ht = estimatePayload['heightText']?.toString() ?? '';
    final len = _parseDim(lt);
    final h = _parseDim(ht);
    final perPanel = MaterialPricingDoc.rectAreaSqFtFromFeet(len, h);
    final n = estimatePayload['panelCount'];
    final panels = n is int ? n : int.tryParse('$n') ?? 1;
    final totalArea = perPanel * panels;
    final dimLabel = lt.isNotEmpty || ht.isNotEmpty
        ? 'Dimensions (${lt.isNotEmpty ? lt : '—'} × ${ht.isNotEmpty ? ht : '—'})'
        : 'Dimensions';
    return _innerBox(data, [
      _priceRow(data, dimLabel, '${totalArea.toStringAsFixed(2)} sq. ft.'),
      SizedBox(height: data.sy(8)),
      _priceRow(data, 'Panels', '$panels'),
    ]);
  }

  Widget _fallbackInner() {
    final flow = estimatePayload['flowLabel']?.toString().trim() ?? '';
    if (flow.isEmpty) {
      return _innerBox(data, [_priceRow(data, 'Details', 'See total below')]);
    }
    return _innerBox(data, [_priceRow(data, 'Type', flow)]);
  }
}

/// Collapsible product preview above “Estimated Price” on Proposals & Bids.
class HomeOwnerMarketplaceProductImagesCollapsible extends StatefulWidget {
  const HomeOwnerMarketplaceProductImagesCollapsible({
    super.key,
    required this.data,
    required this.estimatePayload,
    this.designId,
    this.homeownerId,
  });

  final ResponsivePageData data;
  final Map<String, dynamic> estimatePayload;
  final String? designId;
  final String? homeownerId;

  @override
  State<HomeOwnerMarketplaceProductImagesCollapsible> createState() =>
      _HomeOwnerMarketplaceProductImagesCollapsibleState();
}

class _HomeOwnerMarketplaceProductImagesCollapsibleState
    extends State<HomeOwnerMarketplaceProductImagesCollapsible> {
  static const _fallbackAsset = 'assets/images/frame_12.png';

  bool _expanded = false;
  List<String> _imageUris = const [];
  bool _loadingFallback = false;

  @override
  void initState() {
    super.initState();
    _imageUris = homeOwnerMarketplaceImageUrisFromPayload(
      widget.estimatePayload,
    );
    if (_imageUris.isEmpty) {
      _loadImagesFromSavedEstimate();
    }
  }

  @override
  void didUpdateWidget(HomeOwnerMarketplaceProductImagesCollapsible oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = homeOwnerMarketplaceImageUrisFromPayload(
      widget.estimatePayload,
    );
    if (next.isNotEmpty) {
      setState(() => _imageUris = next);
      return;
    }
    if (_imageUris.isEmpty && !_loadingFallback) {
      _loadImagesFromSavedEstimate();
    }
  }

  Future<void> _loadImagesFromSavedEstimate() async {
    final designId = widget.designId?.trim() ?? '';
    if (designId.isEmpty || _loadingFallback) return;
    final uid = widget.homeownerId?.trim().isNotEmpty == true
        ? widget.homeownerId!.trim()
        : FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;

    setState(() => _loadingFallback = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('saved_estimates')
          .doc('${uid}_$designId')
          .get();
      if (!mounted) return;
      if (snap.exists) {
        final data = snap.data() ?? {};
        final uris = homeOwnerCoalesceSummaryImageUris(
          previewImageAssets: data['previewImageAssets'] is List
              ? List<dynamic>.from(data['previewImageAssets'] as List)
              : null,
          single: data['previewImageAsset']?.toString(),
        );
        if (uris.isNotEmpty) {
          setState(() => _imageUris = uris);
        }
      }
    } catch (_) {
      // Best-effort; collapsible still works without images.
    } finally {
      if (mounted) setState(() => _loadingFallback = false);
    }
  }

  void _openGallery(int index) {
    final uris = _imageUris.isNotEmpty ? _imageUris : [_fallbackAsset];
    HomeOwnerFullScreenImageGallery.open(
      context,
      images: uris,
      initialIndex: index.clamp(0, uris.length - 1),
      title: 'Design Images',
      fallbackAsset: _fallbackAsset,
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final uris = _imageUris;
    final imageHeight = data.sy(112).clamp(96.0, 128.0);
    final radius = data.sr(12);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(data.sr(14)),
            child: Padding(
              padding: EdgeInsets.zero,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Design Images',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: data.sp(13).clamp(12.0, 13.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(width: data.sx(4)),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Colors.white.withValues(alpha: 0.95),
                      size: data.sr(24),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: _expanded
              ? Column(
                  children: [
                    SizedBox(height: data.sy(8)),
                    if (_loadingFallback && uris.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: data.sy(20)),
                        child: const Center(
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      )
                    else if (uris.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: data.sy(12)),
                        child: Text(
                          'No design images for this listing.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: data.sp(12).clamp(11.0, 12.0),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: imageHeight,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: uris.length,
                          separatorBuilder: (_, _) =>
                              SizedBox(width: data.sx(8)),
                          itemBuilder: (context, index) {
                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => _openGallery(index),
                                borderRadius: BorderRadius.circular(radius),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(radius),
                                  child: SizedBox(
                                    width: imageHeight,
                                    height: imageHeight,
                                    child: HomeOwnerSummaryImageTile(
                                      uri: uris[index],
                                      fit: BoxFit.cover,
                                      fallbackAsset: _fallbackAsset,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    SizedBox(height: data.sy(12)),
                  ],
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// Windows: summary + expand per-window specs; **Budget** (posted) + **Price** (selected profile).
class HomeOwnerMarketplaceWindowsBidCard extends StatefulWidget {
  const HomeOwnerMarketplaceWindowsBidCard({
    super.key,
    required this.data,
    required this.estimatePayload,
    required this.budgetPkr,
  });

  final ResponsivePageData data;
  final Map<String, dynamic> estimatePayload;
  final int budgetPkr;

  @override
  State<HomeOwnerMarketplaceWindowsBidCard> createState() =>
      _HomeOwnerMarketplaceWindowsBidCardState();
}

class _HomeOwnerMarketplaceWindowsBidCardState
    extends State<HomeOwnerMarketplaceWindowsBidCard> {
  static final _pkr = NumberFormat('#,##0.00');

  bool _expanded = false;

  List<Map<String, dynamic>> _parseEstimates() {
    final we = widget.estimatePayload['windowEstimates'];
    final out = <Map<String, dynamic>>[];
    if (we is List) {
      for (final e in we) {
        if (e is Map) out.add(Map<String, dynamic>.from(e));
      }
    }
    return out;
  }

  List<String> _parseWindowNames() {
    final raw = widget.estimatePayload['windowNames'];
    if (raw is! List) return [];
    return raw.map((e) => e.toString()).toList();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final materialType = (widget.estimatePayload['materialType'] ?? 'Aluminum')
        .toString()
        .trim();
    final isUpvc = materialType.toLowerCase() == 'upvc';
    final estimates = _parseEstimates();
    final windowNames = _parseWindowNames();

    final innerChildren = <Widget>[];

    if (estimates.isEmpty) {
      final names = widget.estimatePayload['windowNames'];
      final c = names is List ? names.length : 0;
      innerChildren.addAll([
        _priceRow(
          data,
          'Dimensions',
          c > 0 ? '$c ${c == 1 ? 'window' : 'windows'}' : '—',
        ),
        SizedBox(height: data.sy(8)),
        _priceRow(
          data,
          'Material',
          materialType.isNotEmpty ? materialType : '—',
        ),
        SizedBox(height: data.sy(8)),
        _priceRow(data, isUpvc ? 'Material origin' : 'Selected company', '—'),
      ]);
    } else {
      final dimsSummary = _windowsDimensionsSummary(estimates);
      final companyOrOrigin = isUpvc
          ? _upvcOriginDisplay(estimates)
          : _firstNonEmptyCompany(estimates);
      innerChildren.addAll([
        _priceRow(data, 'Dimensions', dimsSummary),
        SizedBox(height: data.sy(8)),
        _priceRow(
          data,
          'Material',
          materialType.isNotEmpty ? materialType : '—',
        ),
        SizedBox(height: data.sy(8)),
        _priceRow(
          data,
          isUpvc ? 'Material origin' : 'Selected company',
          companyOrOrigin,
        ),
        SizedBox(height: data.sy(10)),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_expanded) ...[
                ..._perWindowDetailBlocks(
                  data,
                  materialType,
                  estimates,
                  windowNames,
                ),
                SizedBox(height: data.sy(10)),
              ],
              Center(
                child: InkWell(
                  onTap: () => setState(() => _expanded = !_expanded),
                  borderRadius: BorderRadius.circular(data.sr(14)),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: data.sx(8),
                      vertical: data.sy(6),
                    ),
                    child: AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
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
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _innerBox(data, innerChildren),
        SizedBox(height: data.sy(14)),
        const Divider(color: Color(0x4DFFFFFF), height: 1),
        SizedBox(height: data.sy(14)),
        StreamBuilder<MaterialPricingDoc>(
          stream: MaterialPricingService.watch(),
          builder: (context, snap) {
            final doc = snap.data ?? MaterialPricingDoc.defaults();
            final brandKey =
                WindowEstimateMaterialPricing.selectedBrandKeyForWindows(
                  materialType,
                  estimates,
                );
            final selectedProfileTotal =
                brandKey != null && estimates.isNotEmpty
                ? WindowEstimateMaterialPricing.totalPkrAcrossWindowsForBrandKey(
                    doc: doc,
                    materialType: materialType,
                    windowEstimates: estimates,
                    brandKey: brandKey,
                  )
                : null;
            final budgetAmount =
                selectedProfileTotal ??
                (widget.budgetPkr > 0 ? widget.budgetPkr.toDouble() : null);
            return _footerMoneyRow(
              data,
              title: 'Budget',
              showApprox: selectedProfileTotal != null,
              amountDouble: budgetAmount,
              largeValue: true,
            );
          },
        ),
        SizedBox(height: data.sy(12)),
        _footerDisclaimer(data),
      ],
    );
  }

  List<Widget> _perWindowDetailBlocks(
    ResponsivePageData data,
    String materialType,
    List<Map<String, dynamic>> estimates,
    List<String> windowNames,
  ) {
    final out = <Widget>[];
    for (var i = 0; i < estimates.length; i++) {
      final est = estimates[i];
      final rawName = i < windowNames.length ? windowNames[i].trim() : '';
      final title = rawName.isEmpty ? 'Window ${i + 1}' : rawName;
      if (i > 0) {
        out.addAll([
          SizedBox(height: data.sy(12)),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.35)),
          SizedBox(height: data.sy(12)),
        ]);
      }
      out.add(
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: data.sp(15).clamp(13.0, 15.0),
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      out.add(SizedBox(height: data.sy(10)));
      out.addAll(_perWindowSpecRows(data, est, materialType));
    }
    return out;
  }

  List<Widget> _perWindowSpecRows(
    ResponsivePageData data,
    Map<String, dynamic> est,
    String materialType,
  ) {
    Widget infoRow(
      String leftTitle,
      String leftValue,
      String rightTitle,
      String rightValue,
    ) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _specItem(data, title: leftTitle, value: leftValue),
          ),
          SizedBox(width: data.sx(14)),
          Expanded(
            child: _specItem(data, title: rightTitle, value: rightValue),
          ),
        ],
      );
    }

    final gaugeLabel = WindowEstimateMaterialPricing.gaugeOrPlaceholder(
      est,
      materialType,
    );
    final frameColor = WindowEstimateMaterialPricing.frameColorLabel(
      est,
      materialType,
    );
    final glassColorLabel = WindowEstimateMaterialPricing.glassColorLabel(est);
    final glazingLabel = WindowEstimateMaterialPricing.glazingLabel(est);
    final panels = '${WindowEstimateMaterialPricing.panelCount(est)}';
    final meshYes = WindowEstimateMaterialPricing.hasMesh(est);
    final georgian = WindowEstimateMaterialPricing.georgianBarLabel(est);
    final frameW = (est['frame_width'] ?? '—').toString().trim();
    final glassTypeRaw = (est['glass_type'] ?? '—').toString().trim();
    final glassThick = (est['glass_thickness'] ?? '—').toString().trim();
    final windowTypeLabel = _marketplaceOpeningTypeLabel(est);

    return [
      infoRow('Gauge', gaugeLabel, 'Window Color', frameColor),
      SizedBox(height: data.sy(8)),
      infoRow('Glazing Type', glazingLabel, 'Glass Color', glassColorLabel),
      SizedBox(height: data.sy(8)),
      infoRow(
        'Frame Width',
        frameW.isEmpty ? '—' : frameW,
        'Window Type',
        windowTypeLabel,
      ),
      SizedBox(height: data.sy(8)),
      infoRow(
        'Glass Type',
        glassTypeRaw.isEmpty
            ? '—'
            : _marketplaceGlassTypeSummaryDisplay(glassTypeRaw),
        'Glass Thickness',
        glassThick.isEmpty ? '—' : glassThick,
      ),
      SizedBox(height: data.sy(8)),
      infoRow('Mesh', meshYes ? 'Yes' : 'No', 'Panels', panels),
      SizedBox(height: data.sy(8)),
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
            color: Colors.white.withValues(alpha: 0.9),
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w400,
          ),
        ),
        SizedBox(height: data.sy(2)),
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: data.sp(14).clamp(12.0, 14.0),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _footerMoneyRow(
    ResponsivePageData data, {
    required String title,
    required bool showApprox,
    required double? amountDouble,
    required bool largeValue,
  }) {
    final valueText = amountDouble == null
        ? '—'
        : 'PKR. ${_pkr.format(amountDouble)}';
    final valueSize = largeValue
        ? data.sp(24).clamp(20.0, 24.0)
        : data.sp(18).clamp(16.0, 18.0);
    final valueWeight = largeValue ? FontWeight.w700 : FontWeight.w600;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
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
            if (showApprox)
              Text(
                'APPROX',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(8).clamp(7.0, 8.0),
                  fontWeight: FontWeight.w800,
                ),
              ),
            Text(
              valueText,
              style: TextStyle(
                color: Colors.white,
                fontSize: valueSize,
                fontWeight: valueWeight,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String _marketplaceOpeningTypeLabel(Map<String, dynamic> w) {
  final k = WindowEstimateMaterialPricing.openingKind(w);
  return switch (k) {
    'hinged' => 'Hinged',
    'fixed' => 'Fixed',
    _ => 'Sliding',
  };
}

String _marketplaceGlassTypeSummaryDisplay(String raw) {
  final t = raw.trim();
  if (t.isEmpty) return '—';
  final lower = t.toLowerCase();
  if (lower.contains('non') && lower.contains('tamper')) return 'Non-tempered';
  if (lower.contains('tamper') || lower == 'tempered') return 'Tempered';
  return t;
}

String _windowRowDimsDisplay(Map<String, dynamic> w) {
  final wt = w['widthText']?.toString().trim();
  final ht = w['heightText']?.toString().trim();
  if (wt != null && wt.isNotEmpty && ht != null && ht.isNotEmpty) {
    return '$wt × $ht';
  }
  final wv = (w['width'] ?? '').toString().trim();
  final hv = (w['height'] ?? '').toString().trim();
  if (wv.isNotEmpty && hv.isNotEmpty) return '$wv × $hv';
  return '—';
}

String _windowsDimensionsSummary(List<Map<String, dynamic>> estimates) {
  if (estimates.isEmpty) return '—';
  final parts = <String>[];
  for (final w in estimates) {
    final d = _windowRowDimsDisplay(w);
    if (d != '—') parts.add(d);
  }
  if (parts.isEmpty) return '—';
  if (parts.length == 1) return parts.first;
  return '${parts.length} windows: ${parts.join(', ')}';
}

String _firstNonEmptyCompany(List<Map<String, dynamic>> estimates) {
  for (final r in estimates) {
    final c = (r['company'] ?? '').toString().trim();
    if (c.isNotEmpty) return c;
  }
  return '—';
}

String _upvcOriginDisplay(List<Map<String, dynamic>> estimates) {
  final raw = WindowEstimateMaterialPricing.firstNonEmptyMaterialOrigin(
    estimates,
  );
  if (raw == null || raw.isEmpty) return '—';
  return normalizeUpvcMaterialOrigin(raw);
}

Widget _innerBox(ResponsivePageData data, List<Widget> children) {
  return Container(
    width: double.infinity,
    padding: EdgeInsets.all(data.sx(16)),
    decoration: BoxDecoration(
      color: const Color(0x1AFFFFFF),
      borderRadius: BorderRadius.circular(data.sr(16)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

Widget _footerDisclaimer(ResponsivePageData data) {
  return Container(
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
  );
}

Widget _priceRow(ResponsivePageData data, String label, String value) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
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
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.right,
          maxLines: _expandedMaxLinesForDims(label, value),
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white,
            fontSize: data.sp(14).clamp(13.0, 14.0),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

int _expandedMaxLinesForDims(String label, String value) {
  if (label == 'Dimensions' && value.length > 42) return 8;
  return 5;
}

Map<String, dynamic> bidProjectEstimatePayload(Map<String, dynamic> d) {
  final raw = d['estimatePayload'];
  if (raw is! Map) return {};
  return Map<String, dynamic>.from(raw);
}

int bidProjectEstimatedAmountPkr(Map<String, dynamic> d) {
  final raw = d['estimatePayload'];
  if (raw is Map) {
    final p = Map<String, dynamic>.from(raw);
    final bp = p['budgetPkr'];
    if (bp is int) return bp;
    if (bp is num) return bp.round();
    final tb = p['totalBudget'];
    if (tb is int) return tb;
    if (tb is num) return tb.round();
    final we = p['windowEstimates'];
    if (we is List) {
      var sum = 0.0;
      for (final e in we) {
        if (e is Map) {
          final t = e['total'];
          if (t is num) sum += t.toDouble();
        }
      }
      if (sum > 0) return sum.round();
    }
  }
  final v = d['estimatedAmountByApp'];
  if (v is int) return v;
  if (v is num) return v.round();
  return 0;
}
