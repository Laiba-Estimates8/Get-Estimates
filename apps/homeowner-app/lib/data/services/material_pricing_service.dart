import 'package:cloud_firestore/cloud_firestore.dart';

class MaterialPricingLine {
  const MaterialPricingLine({
    required this.id,
    required this.label,
    required this.pricePerSqft,
  });

  final String id;
  final String label;
  final double pricePerSqft;
}

/// Central PKR/sq ft rates from `app_config/material_pricing` (admin panel).
class MaterialPricingDoc {
  MaterialPricingDoc({
    required this.baseInstallationFeePkr,
    required this.linesById,
    required this.aluminumPanelHandleProfiles,
    required this.glassPricing,
  });

  final double baseInstallationFeePkr;
  final Map<String, MaterialPricingLine> linesById;

  /// Aluminum panels: handle profile → local|imported → PKR/sq ft.
  final Map<String, Map<String, double>> aluminumPanelHandleProfiles;

  /// Clear glass + glass color add-ons (nested maps, merged from Firestore).
  final Map<String, dynamic> glassPricing;

  static List<MaterialPricingLine> _defaultLines() {
    return const [
      MaterialPricingLine(
        id: 'wardrobe_panels.aluminum',
        label: 'Wardrobe & aluminum panels',
        pricePerSqft: 2160,
      ),
    ];
  }

  static Map<String, dynamic> _defaultGlassPricing() {
    return {
      'clear': {
        'nonTampered': {
          'single': {'6mm': 245.0},
        },
        'tampered': {
          'single': {'6mm': 345.0},
        },
      },
      'colorAddons': {
        '6mm': {
          'nonTampered': {
            'brown': 75.0,
            'green': 75.0,
            'blue': 75.0,
            'grey': 145.0,
            'mercury_brown': 175.0,
            'mercury_green': 175.0,
            'mercury_blue': 175.0,
            'mercury_grey': 230.0,
          },
          'tampered': {
            'brown': 175.0,
            'green': 175.0,
            'blue': 175.0,
            'grey': 245.0,
            'mercury_brown': 275.0,
            'mercury_green': 275.0,
            'mercury_blue': 275.0,
            'mercury_grey': 230.0,
          },
        },
      },
    };
  }

  static Map<String, Map<String, double>>
  _defaultAluminumPanelHandleProfiles() {
    return {
      'round_collar': {'local': 0.0, 'imported': 0.0},
      'straight_collar': {'local': 0.0, 'imported': 0.0},
      'straight_collar_lines': {'local': 0.0, 'imported': 0.0},
      'straight_collar_grains': {'local': 0.0, 'imported': 0.0},
    };
  }

  static dynamic _deepCopyDyn(dynamic x) {
    if (x is Map) {
      return Map<String, dynamic>.from(
        x.map((k, v) => MapEntry(k.toString(), _deepCopyDyn(v))),
      );
    }
    if (x is List) {
      return x.map(_deepCopyDyn).toList();
    }
    return x;
  }

  static void _mergeNumericTree(
    Map<String, dynamic> dst,
    Map<String, dynamic> src,
  ) {
    for (final e in src.entries) {
      final dv = dst[e.key];
      final sv = e.value;
      if (sv is Map && dv is Map) {
        final dvMap = Map<String, dynamic>.from(dv);
        dst[e.key] = dvMap;
        _mergeNumericTree(dvMap, Map<String, dynamic>.from(sv));
      } else if (sv is num) {
        final n = sv.toDouble();
        if (n >= 0) dst[e.key] = n;
      }
    }
  }

  static MaterialPricingDoc defaults() {
    final lines = _defaultLines();
    final gp = _deepCopyDyn(_defaultGlassPricing()) as Map<String, dynamic>;
    return MaterialPricingDoc(
      baseInstallationFeePkr: 50,
      linesById: {for (final l in lines) l.id: l},
      aluminumPanelHandleProfiles: _defaultAluminumPanelHandleProfiles(),
      glassPricing: gp,
    );
  }

  static MaterialPricingDoc fromFirestore(Map<String, dynamic>? data) {
    final def = defaults();
    if (data == null) return def;

    final baseRaw = (data['baseInstallationFeePkr'] as num?)?.toDouble();
    final base = (baseRaw != null && baseRaw >= 0)
        ? baseRaw
        : def.baseInstallationFeePkr;

    final map = Map<String, MaterialPricingLine>.from(def.linesById);
    final rawLines = data['lines'];
    if (rawLines is List) {
      for (final item in rawLines) {
        if (item is! Map) continue;
        final id = (item['id'] ?? '').toString().trim();
        if (id.isEmpty) continue;
        final existing = map[id];
        final labelRaw = (item['label'] ?? '').toString().trim();
        final label = labelRaw.isNotEmpty ? labelRaw : (existing?.label ?? id);
        final p = (item['pricePerSqft'] as num?)?.toDouble();
        final price = (p != null && p >= 0) ? p : (existing?.pricePerSqft ?? 0);
        map[id] = MaterialPricingLine(
          id: id,
          label: label,
          pricePerSqft: price,
        );
      }
    }

    final gp = _deepCopyDyn(_defaultGlassPricing()) as Map<String, dynamic>;
    final rawG = data['glassPricing'];
    if (rawG is Map) {
      _mergeNumericTree(gp, Map<String, dynamic>.from(rawG));
    }

    final handleProfiles =
        _deepCopyDyn(_defaultAluminumPanelHandleProfiles())
            as Map<String, dynamic>;
    final rawAlPanel = data['aluminumPanelPricing'];
    if (rawAlPanel is Map) {
      final rawHandles = rawAlPanel['handleProfiles'];
      if (rawHandles is Map) {
        for (final e in rawHandles.entries) {
          final key = e.key.toString();
          final v = e.value;
          if (v is! Map) continue;
          if (!handleProfiles.containsKey(key)) continue;
          final dst = handleProfiles[key];
          if (dst is! Map) continue;
          final local = (v['local'] as num?)?.toDouble();
          final imported = (v['imported'] as num?)?.toDouble();
          if (local != null && local >= 0) dst['local'] = local;
          if (imported != null && imported >= 0) dst['imported'] = imported;
        }
      }
    }
    final typedHandleProfiles = <String, Map<String, double>>{};
    for (final e in handleProfiles.entries) {
      final m = e.value;
      if (m is! Map) continue;
      typedHandleProfiles[e.key] = {
        'local': (m['local'] as num?)?.toDouble() ?? 0.0,
        'imported': (m['imported'] as num?)?.toDouble() ?? 0.0,
      };
    }

    return MaterialPricingDoc(
      baseInstallationFeePkr: base,
      linesById: map,
      aluminumPanelHandleProfiles: typedHandleProfiles.isEmpty
          ? def.aluminumPanelHandleProfiles
          : typedHandleProfiles,
      glassPricing: gp,
    );
  }

  double rateFor(String id) => linesById[id]?.pricePerSqft ?? 0;

  static bool _isGlassTempered(dynamic glassTypeRaw) {
    final s = (glassTypeRaw ?? '').toString().toLowerCase();
    if (s.contains('non') && s.contains('tamper')) return false;
    return s.contains('tamper');
  }

  static String normalizeGlassColorId(dynamic raw) {
    final s = (raw ?? '').toString().trim().toLowerCase();
    if (s.isEmpty || s == 'clear') return 'clear';
    const mercury = {
      'mercury brown': 'mercury_brown',
      'mercury green': 'mercury_green',
      'mercury blue': 'mercury_blue',
      'mercury grey': 'mercury_grey',
    };
    if (mercury.containsKey(s)) return mercury[s]!;
    if (s == 'black') return 'black'; // treated as clear/no addon for panels
    if (s == 'brown' || s == 'green' || s == 'blue' || s == 'grey') return s;
    return 'clear';
  }

  double _readGlassNum(List<String> path, [double fallback = 0]) {
    dynamic cur = glassPricing;
    for (final p in path) {
      if (cur is! Map) return fallback;
      cur = cur[p];
    }
    if (cur is num) return cur.toDouble();
    return fallback;
  }

  double clearGlassPkrSqft(String materialType, Map<String, dynamic> w) {
    final tempered = _isGlassTempered(w['glass_type']);
    final branch = tempered ? 'tampered' : 'nonTampered';
    // Aluminum panels: single glazing, fixed 6mm.
    return _readGlassNum(['clear', branch, 'single', '6mm']);
  }

  double glassColorAddonPkrSqft(Map<String, dynamic> w) {
    final cid = normalizeGlassColorId(w['glass_color']);
    if (cid == 'clear') return 0;
    // Panels: treat unsupported colors as no addon.
    const allowed = {
      'brown',
      'green',
      'blue',
      'grey',
      'mercury_brown',
      'mercury_green',
      'mercury_blue',
      'mercury_grey',
    };
    if (!allowed.contains(cid)) return 0;
    final tempered = _isGlassTempered(w['glass_type']);
    final branch = tempered ? 'tampered' : 'nonTampered';
    return _readGlassNum(['colorAddons', '6mm', branch, cid]);
  }

  double aluminumPanelHandleProfilePkrSqft(int? handleProfileIndex) {
    final key = switch (handleProfileIndex) {
      0 => 'round_collar',
      1 => 'straight_collar',
      2 => 'straight_collar_lines',
      3 => 'straight_collar_grains',
      _ => '',
    };
    if (key.isEmpty) return 0;
    final side = (handleProfileIndex == 3) ? 'imported' : 'local';
    return aluminumPanelHandleProfiles[key]?[side] ?? 0;
  }

  static double rectAreaSqFtFromFeet(double lengthFt, double heightFt) {
    if (lengthFt <= 0 || heightFt <= 0) return 0;
    return lengthFt * heightFt;
  }
}

class MaterialPricingService {
  MaterialPricingService._();

  static Stream<MaterialPricingDoc> watch() {
    return FirebaseFirestore.instance
        .collection('app_config')
        .doc('material_pricing')
        .snapshots()
        .map((s) => MaterialPricingDoc.fromFirestore(s.data()));
  }
}
