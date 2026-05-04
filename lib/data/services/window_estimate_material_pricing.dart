import 'package:app/core/home_owner/aluminum_glass_color_options.dart';
import 'package:app/core/home_owner/upvc_material_origin_options.dart';
import 'package:app/data/services/material_pricing_service.dart';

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

  static const _glassColors8mm = [
    'Clear',
    'Brown',
    'Green',
    'Blue',
    'Grey',
  ];

  static double parseFeet(String raw) {
    final cleaned = raw.trim().toLowerCase().replaceAll('ft', '');
    final match = RegExp(r'(\d+(\.\d+)?)').firstMatch(cleaned);
    final value = match == null ? null : double.tryParse(match.group(1)!);
    if (value == null || value <= 0) return 0;
    return value;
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
    final raw =
        (w['window_type_id'] ?? w['windowTypeId'] ?? '').toString().toLowerCase();
    if (raw.contains('hinge')) return 'hinged';
    if (raw.contains('fixed')) return 'fixed';
    return 'sliding';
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

  /// PKR total for one brand profile (comparison tiles).
  ///
  /// All rates resolve from Firestore `app_config/material_pricing` via [MaterialPricingDoc]:
  /// - **Aluminum**: [aluminumRates], [aluminumColorAddons], [glassPricing], mesh.
  /// - **UPVC**: [upvcPricing] profile matrix; if a cell is missing, falls back to admin
  ///   line ids [MaterialPricingDoc.lineWindowsUpvcSingle] /
  ///   [MaterialPricingDoc.lineWindowsUpvcDouble]. Clear + tinted glass use [glassPricing]
  ///   for both materials ([windowClearGlassPkrSqft], [windowGlassColorAddonPkrSqft]).
  static double totalPkrForBrand({
    required MaterialPricingDoc doc,
    required String materialType,
    required Map<String, dynamic> estimate,
    required String brandKey,
    required double areaSqFt,
    required bool hasMesh,
  }) {
    final gi = glazingIndex(estimate);
    final gauge = (estimate['gauge'] ?? '0.9mm').toString().trim();
    final frameW = (estimate['frame_width'] ?? '60mm').toString().trim();
    final opening = openingKind(estimate);
    final wGlass = estimateWithGlassColorForPricing(estimate);

    double frame = 0;
    if (materialType == 'Aluminum') {
      frame += doc.aluminumWindowFramePkrSqft(brandKey, gi, gauge);
      frame += doc.aluminumFinishAddonPkrSqft(
        frameColorLabel(estimate, materialType),
        gi,
      );
    } else {
      frame = doc.upvcWindowFramePkrSqft(brandKey, gi, frameW, opening);
      if (frame <= 0) {
        frame = doc.upvcLegacyLineFramePkrSqft(gi);
      }
    }

    final clear = doc.windowClearGlassPkrSqft(materialType, wGlass);
    final tint = doc.windowGlassColorAddonPkrSqft(wGlass);
    final mesh = hasMesh ? doc.meshZigzagHingedPkrSqft : 0.0;
    final ratePerSqFt = frame + clear + tint + mesh;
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
      preferredUpvcMaterialOrigin:
          materialType == 'UPVC' && origin.isNotEmpty ? origin : null,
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
    const labels = <String>[
      'Belgium',
      'German',
      'Turkey',
      'China',
      'Pakistan',
    ];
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
    final pref = preferredUpvcMaterialOrigin ??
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
      for (final t in order)
        (label: t.label, total: sums[t.label] ?? 0.0),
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

  static String gaugeOrPlaceholder(Map<String, dynamic> w, String materialType) {
    if (materialType != 'Aluminum') return '—';
    final g = (w['gauge'] ?? '').toString().trim();
    return g.isEmpty ? '—' : g;
  }

  static int panelCount(Map<String, dynamic> w) {
    final raw = w['window_panel_count'] ?? w['panel_count'] ?? w['windowPanelCount'];
    if (raw is int) return raw.clamp(1, 99);
    final p = int.tryParse('$raw');
    return (p ?? 1).clamp(1, 99);
  }

  static bool hasMesh(Map<String, dynamic> w) {
    final raw = w['has_mesh'] ?? w['mesh'];
    if (raw is bool) return raw;
    final s = raw.toString().toLowerCase();
    return s == 'true' || s == 'yes' || s == '1';
  }
}
