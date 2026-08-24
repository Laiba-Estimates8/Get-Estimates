import 'package:app/features/estimates/shared/domain/support/aluminum_glass_color_options.dart';
import 'package:app/features/estimates/shared/domain/support/upvc_material_origin_options.dart';
import 'package:app/features/estimates/shared/data/services/material_pricing_service.dart';
import 'package:app/shared/presentation/feet_inches_converter.dart';

/// Resolves window estimate rows + admin [MaterialPricingDoc] into PKR totals.
class WindowEstimateMaterialPricing {
  WindowEstimateMaterialPricing._();

  static const _aluminumFrameColors = [
    'White',
    'Black',
    'Silver',
    'Champaign',
    'Wooden',
    'Texture',
    'Black Anodize',
    'Custom color',
  ];

  static const _upvcFrameColors = ['White', 'Black', 'Grey', 'Wooden'];

  static const _glassColors8mm = ['Clear', 'Brown', 'Green', 'Blue', 'Grey'];

  static double parseFeet(String raw) {
    // Normalize legacy working-drawing values before pricing. A bare `126`
    // from an inch-based drawing must be 10.5ft, not 126ft.
    final normalized = FeetInchesConverter.normalizeWindowDimension(raw);
    final value = FeetInchesConverter.parseFeet(normalized);
    return value > 0 ? value : 0;
  }

  static double areaSqFt(Map<String, dynamic> w) {
    final wf = parseFeet((w['width'] ?? '').toString());
    final hf = parseFeet((w['height'] ?? '').toString());
    return MaterialPricingDoc.rectAreaSqFtFromFeet(wf, hf);
  }

  static int glazingIndex(Map<String, dynamic> w) {
    final raw = w['glazing_index'];
    if (raw is int) return raw;
    return int.tryParse('$raw') ?? 0;
  }

  static String frameColorLabel(Map<String, dynamic> w, String materialType) {
    final idx = w['frame_color_index'];
    final i = idx is int ? idx : int.tryParse('$idx') ?? -1;
    if (i < 0) return '—';
    if (materialType == 'Aluminum') {
      if (i >= _aluminumFrameColors.length) return '—';
      return _aluminumFrameColors[i];
    }
    if (i >= _upvcFrameColors.length) return '—';
    return _upvcFrameColors[i];
  }

  static String glassColorLabel(Map<String, dynamic> w) {
    final idx = w['glass_color_index'];
    final i = idx is int ? idx : int.tryParse('$idx') ?? -1;
    if (i < 0) return 'Clear';
    final thick = (w['glass_thickness'] ?? '').toString().trim();
    final list = thick == '8mm' ? _glassColors8mm : kAluminumGlassColors6mm;
    if (i >= list.length) return 'Clear';
    return list[i];
  }

  /// Maps inspiration / saved `window_type_id` to admin uPVC matrix keys.
  static String openingKind(Map<String, dynamic> w) {
    final raw = (w['window_type_id'] ?? w['windowTypeId'] ?? '')
        .toString()
        .toLowerCase();
    if (raw.contains('hinge')) return 'hinged';
    if (raw.contains('fixed')) return 'fixed';
    return 'sliding';
  }

  static String? meshLabel(Map<String, dynamic> w) {
    return switch (openingKind(w)) {
      'hinged' => 'Zigzag Fly Mesh',
      'fixed' => null,
      _ => 'Mesh',
    };
  }

  static double meshRatePkrSqft(
    MaterialPricingDoc doc,
    Map<String, dynamic> estimate,
  ) {
    return switch (openingKind(estimate)) {
      'hinged' => doc.meshZigzagHingedPkrSqft,
      'fixed' => 0,
      // Sliding mesh is automatically included in the window selection and
      // has no separate Material Pricing V2 charge.
      _ => 0,
    };
  }

  static String aluminumCompanyToBrandId(String label) {
    return switch (label.trim()) {
      'Chawla' => 'chawla',
      'Prime' => 'prime',
      'PAK - Alco' => 'pak_alco',
      'Alcon' => 'alcon',
      'Metallife' => 'metallife',
      'Metallex' => 'metallex',
      'Premium' => 'premium',
      'PAK - Altech' => 'pak_altech',
      _ => 'chawla',
    };
  }

  static String upvcOriginToBrandKey(String materialOrigin) {
    final n = normalizeUpvcMaterialOrigin(materialOrigin);
    return switch (n) {
      'Belgium (Decqunike)' => 'belgium_deceuninck',
      'German (Veka)' => 'germany_veka',
      'Turkey (Wintech)' => 'turkey_wintech',
      'China' => 'china',
      'Pakistan' => 'pakistan',
      _ => 'belgium_deceuninck',
    };
  }

  static Map<String, dynamic> estimateWithGlassColorForPricing(
    Map<String, dynamic> w,
  ) {
    final m = Map<String, dynamic>.from(w);
    m['glass_color'] = glassColorLabel(w);
    return m;
  }

  static String operationLabel(Map<String, dynamic> estimate) {
    final kind = openingKind(estimate);
    if (kind == 'fixed') return 'Fixed';
    if (kind == 'hinged') return 'Hinged';
    return 'Sliding';
  }

  static bool isGlassTempered(dynamic glassTypeRaw) {
    final s = (glassTypeRaw ?? '').toString().toLowerCase();
    if (s.contains('non') && s.contains('tamper')) return false;
    return s.contains('tamper');
  }

  static String? panelConfiguration(Map<String, dynamic> estimate) {
    final raw =
        estimate['panelConfiguration'] ?? estimate['panel_configuration'];
    final s = raw == null ? '' : raw.toString().trim();
    return s.isEmpty ? null : s;
  }

  static double formulaValue(
    String formulaType,
    double widthFt,
    double heightFt,
  ) {
    switch (formulaType.trim()) {
      case 'PERIMETER':
        return 2.0 * (widthFt + heightFt);
      case 'WIDTH_2':
        return 2.0 * widthFt;
      case 'HEIGHT_2':
        return 2.0 * heightFt;
      case 'HEIGHT_4':
        return 4.0 * heightFt;
      case 'WIDTH_4':
        return 4.0 * widthFt;
      case 'HEIGHT_4_WIDTH_2':
        return 4.0 * heightFt + 2.0 * widthFt;
      case 'HEIGHT_4_WIDTH_4':
        return 4.0 * heightFt + 4.0 * widthFt;
      case 'HEIGHT_1_WIDTH_1':
        return heightFt + widthFt;
      case 'HEIGHT_1_WIDTH_2':
        return heightFt + 2.0 * widthFt;
      case 'HEIGHT_2_WIDTH_1':
        return 2.0 * heightFt + widthFt;
      case 'HEIGHT_2_WIDTH_2':
        return 2.0 * heightFt + 2.0 * widthFt;
      default:
        return 0;
    }
  }

  static double aluminumSectionTotalV2(
    MaterialPricingDoc doc,
    Map<String, dynamic> estimate,
    String brandKey,
  ) {
    final rows = doc.aluminumSectionPricesV2;
    if (rows.isEmpty) return 0;
    final glazing = glazingIndex(estimate) == 1
        ? 'Double Glaze'
        : 'Single Glaze';
    final gauge = (estimate['gauge'] ?? '0.9mm').toString().trim();
    final operation = operationLabel(estimate);
    final panelConfig = panelConfiguration(estimate);
    final brandId = brandKey.trim().toLowerCase();

    double total = 0;
    for (final raw in rows) {
      if (raw['active'] == false) continue;
      if ((raw['brandId'] ?? '').toString().trim().toLowerCase() != brandId) {
        continue;
      }
      if ((raw['glazing'] ?? '').toString().trim() != glazing) continue;
      if ((raw['gauge'] ?? '').toString().trim() != gauge) continue;
      if ((raw['operation'] ?? '').toString().trim() != operation) continue;
      final rowPanel = (raw['panelConfiguration'] ?? '').toString().trim();
      if (rowPanel.isNotEmpty &&
          panelConfig != null &&
          rowPanel.toLowerCase() != panelConfig.toLowerCase()) {
        continue;
      }
      final formulaType = (raw['formulaType'] ?? '').toString().trim();
      final requiresUserInput =
          raw['requiresUserInput'] == true || formulaType == 'MANUAL';
      if (requiresUserInput) continue;
      final pricePerSqft =
          (raw['pricePerSqft'] as num?)?.toDouble() ??
          (raw['sourcePricePerSqft'] as num?)?.toDouble() ??
          // Existing Firestore rows used the old field name. Their values
          // are now interpreted as SFT rates, never as RFT rates.
          (raw['pricePerRft'] as num?)?.toDouble() ??
          (raw['sourcePricePerRft'] as num?)?.toDouble() ??
          0;
      total += areaSqFt(estimate) * pricePerSqft;
    }
    return total;
  }

  static double aluminumAddonTotalV2(
    MaterialPricingDoc doc,
    Map<String, dynamic> estimate,
    String brandKey,
    double areaSqFt,
  ) {
    final rows = doc.aluminumColorAddonRowsV2;
    if (rows.isEmpty) return 0;
    final brandId = brandKey.trim().toLowerCase();
    final frameColor = frameColorLabel(
      estimate,
      'Aluminum',
    ).trim().toLowerCase();
    for (final raw in rows) {
      if (raw['active'] == false) continue;
      if ((raw['brandId'] ?? '').toString().trim().toLowerCase() != brandId) {
        continue;
      }
      final label = (raw['frameColorAddOn'] ?? raw['addonId'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      if (label != frameColor) continue;
      final priceValue =
          (raw['priceValue'] as num?)?.toDouble() ??
          (raw['sourcePriceValue'] as num?)?.toDouble() ??
          0;
      if (priceValue <= 0) return 0;
      return priceValue * areaSqFt;
    }
    return 0;
  }

  static double glassTotalV2(
    MaterialPricingDoc doc,
    Map<String, dynamic> estimate,
    double areaSqFt,
    String materialType,
  ) {
    if (materialType.toLowerCase() != 'aluminum') return 0;
    final rows = doc.glassRateRowsV2;
    if (rows.isEmpty) return 0;
    final glazing = glazingIndex(estimate) == 1
        ? 'Double Glaze'
        : 'Single Glaze';
    final temperedStatus = isGlassTempered(estimate['glass_type'])
        ? 'Tempered'
        : 'Non-Tempered';
    final gauge = glazing == 'Double Glaze'
        ? '6mm + 6mm + 8mm spacer'
        : ((estimate['glass_thickness'] ?? '').toString().trim() == '8mm'
              ? '8mm'
              : '6mm');
    final glassColor = MaterialPricingDoc.normalizeGlassColorId(
      estimateWithGlassColorForPricing(estimate)['glass_color'],
    );
    for (final raw in rows) {
      if (raw['active'] == false) continue;
      if ((raw['glazing'] ?? '').toString().trim() != glazing) continue;
      if ((raw['temperedStatus'] ?? '').toString().trim() != temperedStatus) {
        continue;
      }
      if ((raw['gauge'] ?? '').toString().trim() != gauge) continue;
      if (MaterialPricingDoc.normalizeGlassColorId(raw['glassColor']) !=
          glassColor) {
        continue;
      }
      final price =
          (raw['pricePerSft'] as num?)?.toDouble() ??
          (raw['sourcePricePerSft'] as num?)?.toDouble() ??
          0;
      if (price > 0) return price * areaSqFt;
    }
    return 0;
  }

  static String? georgianBarDesignId(Map<String, dynamic> estimate) {
    if (glazingIndex(estimate) != 1 ||
        estimate['is_georgian_bar_enabled'] != true) {
      return null;
    }
    final rawId = (estimate['georgian_bar_design_id'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (rawId.isNotEmpty) return rawId;
    final rawIndex = estimate['georgian_bar_design_index'];
    final index = rawIndex is int ? rawIndex : int.tryParse('$rawIndex');
    return switch (index) {
      0 => 'grid_2x2',
      1 => 'grid_3x3',
      2 => 'grid_2x3',
      3 => 'grid_3x2',
      _ => null,
    };
  }

  static String georgianBarDesignLabel(Map<String, dynamic> estimate) {
    return switch (georgianBarDesignId(estimate)) {
      'grid_2x2' => '2 × 2',
      'grid_3x3' => '3 × 3',
      'grid_2x3' => '2 × 3',
      'grid_3x2' => '3 × 2',
      _ => '—',
    };
  }

  static double georgianBarTotalV2(
    MaterialPricingDoc doc,
    Map<String, dynamic> estimate,
  ) {
    if (glazingIndex(estimate) != 1 ||
        estimate['is_georgian_bar_enabled'] != true) {
      return 0;
    }
    return doc.georgianBarPkrSqft * areaSqFt(estimate);
  }

  /// PKR total for one brand profile (comparison tiles).
  ///
  /// All rates resolve from Firestore `app_config/material_pricing` via [MaterialPricingDoc]:
  /// - **Aluminum**: [aluminumRates], [aluminumColorAddons], [glassPricing], mesh.
  /// - **UPVC**: [upvcPricing] profile matrix; if a cell is missing, falls back to admin
  ///   line ids [MaterialPricingDoc.lineWindowsUpvcSingle] /
  ///   [MaterialPricingDoc.lineWindowsUpvcDouble]. Clear + tinted glass use [glassPricing]
  ///   for both materials ([windowClearGlassPkrSqft], [windowGlassColorAddonPkrSqft]).
  static double _aluminumFrameTotalBeforeDiscount({
    required MaterialPricingDoc doc,
    required Map<String, dynamic> estimate,
    required String brandKey,
    required double areaSqFt,
  }) {
    final gi = glazingIndex(estimate);
    final gauge = (estimate['gauge'] ?? '0.9mm').toString().trim();
    final sectionTotal = aluminumSectionTotalV2(doc, estimate, brandKey);
    final addonTotal = aluminumAddonTotalV2(
      doc,
      estimate,
      brandKey,
      areaSqFt,
    );
    final legacyFinishTotal =
        doc.aluminumFinishAddonPkrSqft(
              frameColorLabel(estimate, 'Aluminum'),
              gi,
            ) *
            areaSqFt;
    return sectionTotal > 0
        ? sectionTotal + (addonTotal > 0 ? addonTotal : legacyFinishTotal)
        : doc.aluminumWindowFramePkrSqft(brandKey, gi, gauge) * areaSqFt +
            (addonTotal > 0 ? addonTotal : legacyFinishTotal);
  }

  /// Discount amount in PKR for the aluminium frame portion of one window.
  static double aluminumFrameDiscountAmount({
    required MaterialPricingDoc doc,
    required String materialType,
    required Map<String, dynamic> estimate,
    required String brandKey,
    required double areaSqFt,
  }) {
    if (materialType.trim().toLowerCase() != 'aluminum') return 0;
    return _aluminumFrameTotalBeforeDiscount(
          doc: doc,
          estimate: estimate,
          brandKey: brandKey,
          areaSqFt: areaSqFt,
        ) *
        (doc.aluminumFrameDiscountPercent / 100);
  }

  /// Sum of aluminium frame discount amounts across all windows for one brand.
  static double aluminumFrameDiscountAcrossWindowsForBrandKey({
    required MaterialPricingDoc doc,
    required String materialType,
    required List<Map<String, dynamic>> windowEstimates,
    required String brandKey,
  }) {
    var sum = 0.0;
    for (final estimate in windowEstimates) {
      sum += aluminumFrameDiscountAmount(
        doc: doc,
        materialType: materialType,
        estimate: estimate,
        brandKey: brandKey,
        areaSqFt: areaSqFt(estimate),
      );
    }
    return sum;
  }

  static double totalPkrForBrand({
    required MaterialPricingDoc doc,
    required String materialType,
    required Map<String, dynamic> estimate,
    required String brandKey,
    required double areaSqFt,
    required bool hasMesh,
  }) {
    final gi = glazingIndex(estimate);
    final frameW = (estimate['frame_width'] ?? '60mm').toString().trim();
    final opening = openingKind(estimate);
    final wGlass = estimateWithGlassColorForPricing(estimate);

    if (materialType == 'Aluminum') {
      final glassTotal = glassTotalV2(doc, estimate, areaSqFt, materialType);
      final georgianTotal = georgianBarTotalV2(doc, estimate);
      final hardwareTotal = doc.hardwarePkrSqft * areaSqFt;
      final labourTotal = doc.labourPkrSqft * areaSqFt;
      final meshTotal = hasMesh
          ? meshRatePkrSqft(doc, estimate) * areaSqFt
          : 0.0;
      final frameTotal = _aluminumFrameTotalBeforeDiscount(
        doc: doc,
        estimate: estimate,
        brandKey: brandKey,
        areaSqFt: areaSqFt,
      );
      final discountedFrameTotal =
          frameTotal * (1 - doc.aluminumFrameDiscountPercent / 100);
      final resolvedGlassTotal = glassTotal > 0
          ? glassTotal
          : (doc.windowClearGlassPkrSqft(materialType, wGlass) +
                    doc.windowGlassColorAddonPkrSqft(wGlass)) *
                areaSqFt;

      return doc.baseInstallationFeePkr +
          discountedFrameTotal +
          resolvedGlassTotal +
          georgianTotal +
          meshTotal +
          hardwareTotal +
          labourTotal;
    }

    double frame = doc.upvcWindowFramePkrSqft(brandKey, gi, frameW, opening);
    if (materialType == 'UPVC' && frame <= 0) {
      frame = doc.upvcLegacyLineFramePkrSqft(gi);
    }

    final clear = doc.windowClearGlassPkrSqft(materialType, wGlass);
    final tint = doc.windowGlassColorAddonPkrSqft(wGlass);
    final mesh = hasMesh ? meshRatePkrSqft(doc, estimate) : 0.0;
    final ratePerSqFt =
        frame + clear + tint + mesh + doc.hardwarePkrSqft + doc.labourPkrSqft;
    if (areaSqFt <= 0) return doc.baseInstallationFeePkr;
    return doc.baseInstallationFeePkr + ratePerSqFt * areaSqFt;
  }

  /// First non-empty `material_origin` on any window row (UPVC flow from material screen).
  static String? firstNonEmptyMaterialOrigin(
    List<Map<String, dynamic>> windowEstimates,
  ) {
    for (final r in windowEstimates) {
      final m = (r['material_origin'] ?? '').toString().trim();
      if (m.isNotEmpty) return m;
    }
    return null;
  }

  /// Three comparison rows: Aluminum → Chawla / Prime / Alco; uPVC → top 3 origins.
  static List<({String label, double total})> brandComparisonTotals({
    required MaterialPricingDoc doc,
    required String materialType,
    required Map<String, dynamic> estimate,
    required bool hasMesh,
  }) {
    final origin = (estimate['material_origin'] ?? '').toString().trim();
    final all = allBrandTotals(
      doc: doc,
      materialType: materialType,
      estimate: estimate,
      hasMesh: hasMesh,
      preferredUpvcMaterialOrigin: materialType == 'UPVC' && origin.isNotEmpty
          ? origin
          : null,
    );
    return all.take(3).toList();
  }

  /// All aluminum or uPVC brands from admin [MaterialPricingDoc] (`app_config/material_pricing`).
  ///
  /// For UPVC, frame rates use [MaterialPricingDoc.upvcWindowFramePkrSqft] (admin matrix);
  /// glass uses [MaterialPricingDoc.windowClearGlassPkrSqft] / [windowGlassColorAddonPkrSqft].
  /// When [preferredUpvcMaterialOrigin] is set, that origin’s row is listed first (matches
  /// “Choose material origin” on the material step).
  static List<({String label, double total})> allBrandTotals({
    required MaterialPricingDoc doc,
    required String materialType,
    required Map<String, dynamic> estimate,
    required bool hasMesh,
    String? preferredUpvcMaterialOrigin,
  }) {
    final area = areaSqFt(estimate);
    if (materialType == 'Aluminum') {
      const keys = <String>[
        'chawla',
        'prime',
        'pak_alco',
        'alcon',
        'metallife',
        'metallex',
        'premium',
        'pak_altech',
      ];
      const labels = <String>[
        'Chawla',
        'Prime',
        'Alco',
        'Alcon',
        'Metallife',
        'Metallex',
        'Premium',
        'PAK - Altech',
      ];
      return [
        for (var i = 0; i < keys.length; i++)
          (
            label: labels[i],
            total: totalPkrForBrand(
              doc: doc,
              materialType: materialType,
              estimate: estimate,
              brandKey: keys[i],
              areaSqFt: area,
              hasMesh: hasMesh,
            ),
          ),
      ];
    }
    const keys = <String>[
      'belgium_deceuninck',
      'germany_veka',
      'turkey_wintech',
      'china',
      'pakistan',
    ];
    const labels = <String>['Belgium', 'German', 'Turkey', 'China', 'Pakistan'];
    final rows = [
      for (var i = 0; i < keys.length; i++)
        (
          label: labels[i],
          total: totalPkrForBrand(
            doc: doc,
            materialType: materialType,
            estimate: estimate,
            brandKey: keys[i],
            areaSqFt: area,
            hasMesh: hasMesh,
          ),
        ),
    ];
    final pref = preferredUpvcMaterialOrigin?.trim();
    if (pref != null && pref.isNotEmpty) {
      final prefKey = upvcOriginToBrandKey(pref);
      final j = keys.indexOf(prefKey);
      if (j > 0 && j < rows.length) {
        final picked = rows.removeAt(j);
        rows.insert(0, picked);
      }
    }
    return rows;
  }

  /// Brand key for posted windows: aluminum `company` or UPVC `material_origin`.
  /// Returns null when the selection needed for pricing is missing.
  static String? selectedBrandKeyForWindows(
    String materialType,
    List<Map<String, dynamic>> windowEstimates,
  ) {
    if (windowEstimates.isEmpty) return null;
    final isUpvc = materialType.trim().toLowerCase() == 'upvc';
    if (isUpvc) {
      final o = firstNonEmptyMaterialOrigin(windowEstimates);
      if (o == null || o.isEmpty) return null;
      return upvcOriginToBrandKey(o);
    }
    for (final r in windowEstimates) {
      final c = (r['company'] ?? '').toString().trim();
      if (c.isNotEmpty) return aluminumCompanyToBrandId(c);
    }
    return null;
  }

  /// Sum of [totalPkrForBrand] for each window using the same [brandKey]
  /// (matches how comparison totals are aggregated per window).
  static double totalPkrAcrossWindowsForBrandKey({
    required MaterialPricingDoc doc,
    required String materialType,
    required List<Map<String, dynamic>> windowEstimates,
    required String brandKey,
  }) {
    var sum = 0.0;
    for (final est in windowEstimates) {
      sum += totalPkrForBrand(
        doc: doc,
        materialType: materialType,
        estimate: est,
        brandKey: brandKey,
        areaSqFt: areaSqFt(est),
        hasMesh: hasMesh(est),
      );
    }
    return sum;
  }

  /// Same rows as [allBrandTotals], but each brand’s [total] is the sum of that
  /// brand’s line-item total across every window in [windowEstimates].
  static List<({String label, double total})> allBrandTotalsAcrossWindows({
    required MaterialPricingDoc doc,
    required String materialType,
    required List<Map<String, dynamic>> windowEstimates,
    String? preferredUpvcMaterialOrigin,
  }) {
    final pref =
        preferredUpvcMaterialOrigin ??
        (materialType == 'UPVC'
            ? firstNonEmptyMaterialOrigin(windowEstimates)
            : null);
    if (windowEstimates.isEmpty) {
      return allBrandTotals(
        doc: doc,
        materialType: materialType,
        estimate: const {},
        hasMesh: false,
        preferredUpvcMaterialOrigin: pref,
      );
    }
    final order = allBrandTotals(
      doc: doc,
      materialType: materialType,
      estimate: windowEstimates.first,
      hasMesh: hasMesh(windowEstimates.first),
      preferredUpvcMaterialOrigin: pref,
    );
    final sums = <String, double>{};
    for (final est in windowEstimates) {
      final rows = allBrandTotals(
        doc: doc,
        materialType: materialType,
        estimate: est,
        hasMesh: hasMesh(est),
        preferredUpvcMaterialOrigin: pref,
      );
      for (final r in rows) {
        sums[r.label] = (sums[r.label] ?? 0) + r.total;
      }
    }
    return [
      for (final t in order) (label: t.label, total: sums[t.label] ?? 0.0),
    ];
  }

  /// Width × height in feet → total area (e.g. 6 ft × 7 ft → `42 sqft`).
  static String dimensionsAreaSqFtLabel(Map<String, dynamic> w) {
    final wf = parseFeet((w['width'] ?? '').toString());
    final hf = parseFeet((w['height'] ?? '').toString());
    if (wf <= 0 || hf <= 0) return '—';
    final sq = wf * hf;
    if ((sq - sq.round()).abs() < 0.0001) {
      return '${sq.round()} sqft';
    }
    return '${sq.toStringAsFixed(2)} sqft';
  }

  static String glazingLabel(Map<String, dynamic> w) {
    final g = glazingIndex(w);
    return g == 1 ? 'Double' : 'Single';
  }

  /// Georgian bar only applies to double glazing when the user enabled the toggle.
  static String georgianBarLabel(Map<String, dynamic> w) {
    if (glazingIndex(w) != 1) return 'No';
    return (w['is_georgian_bar_enabled'] == true) ? 'Yes' : 'No';
  }

  static String gaugeOrPlaceholder(
    Map<String, dynamic> w,
    String materialType,
  ) {
    if (materialType != 'Aluminum') return '—';
    final g = (w['gauge'] ?? '').toString().trim();
    return g.isEmpty ? '—' : g;
  }

  static int panelCount(Map<String, dynamic> w) {
    final raw =
        w['window_panel_count'] ?? w['panel_count'] ?? w['windowPanelCount'];
    if (raw is int) return raw.clamp(1, 99);
    final p = int.tryParse('$raw');
    return (p ?? 1).clamp(1, 99);
  }

  static bool hasMesh(Map<String, dynamic> w) {
    if (openingKind(w) == 'fixed') return false;
    final raw = w['has_mesh'] ?? w['mesh'];
    if (raw is bool) return raw;
    final s = raw.toString().toLowerCase();
    return s == 'true' || s == 'yes' || s == '1';
  }
}
