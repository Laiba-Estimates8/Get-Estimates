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

class MaterialPricingDoc {
  MaterialPricingDoc({
    required this.pricingStructureVersion,
    required this.baseInstallationFeePkr,
    required this.linesById,
  });

  final int pricingStructureVersion;
  final double baseInstallationFeePkr;
  final Map<String, MaterialPricingLine> linesById;

  static List<MaterialPricingLine> _defaultLines() {
    return const [
      MaterialPricingLine(
        id: 'windows.upvc.single',
        label: 'Windows · UPVC · Single glazing (legacy fallback)',
        pricePerSqft: 2800,
      ),
      MaterialPricingLine(
        id: 'windows.upvc.double',
        label: 'Windows · UPVC · Double glazing (legacy fallback)',
        pricePerSqft: 3200,
      ),
      MaterialPricingLine(
        id: 'railings.default',
        label: 'Railings',
        pricePerSqft: 2160,
      ),
      MaterialPricingLine(
        id: 'safety_grills.default',
        label: 'Safety Grills',
        pricePerSqft: 2160,
      ),
      MaterialPricingLine(
        id: 'railings_grills.default',
        label: 'Railings & Grills (legacy fallback)',
        pricePerSqft: 2160,
      ),
      MaterialPricingLine(
        id: 'main_gates.default',
        label: 'Main Gates',
        pricePerSqft: 2160,
      ),
      MaterialPricingLine(
        id: 'ceilings.default',
        label: 'Ceilings',
        pricePerSqft: 2160,
      ),
      MaterialPricingLine(
        id: 'wardrobe_panels.aluminum',
        label: 'Wardrobe Panels · Aluminum base',
        pricePerSqft: 2160,
      ),
    ];
  }

  static MaterialPricingDoc defaults() {
    final lines = _defaultLines();
    return MaterialPricingDoc(
      pricingStructureVersion: 2,
      baseInstallationFeePkr: 0,
      linesById: {for (final line in lines) line.id: line},
    );
  }

  static int _intOr(dynamic raw, [int fallback = 0]) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw') ?? fallback;
  }

  static MaterialPricingDoc fromFirestore(Map<String, dynamic>? data) {
    final defaults = MaterialPricingDoc.defaults();
    if (data == null) return defaults;

    final baseRaw = (data['baseInstallationFeePkr'] as num?)?.toDouble();
    final base = (baseRaw != null && baseRaw >= 0)
        ? baseRaw
        : defaults.baseInstallationFeePkr;

    final linesById = Map<String, MaterialPricingLine>.from(defaults.linesById);
    final rawLines = data['lines'];
    final explicitLineIds = <String>{};
    if (rawLines is List) {
      for (final item in rawLines) {
        if (item is! Map) continue;
        final id = (item['id'] ?? '').toString().trim();
        if (id.isEmpty) continue;
        explicitLineIds.add(id);
        final existing = linesById[id];
        final labelRaw = (item['label'] ?? '').toString().trim();
        final label = labelRaw.isNotEmpty ? labelRaw : (existing?.label ?? id);
        final rawPrice = (item['pricePerSqft'] as num?)?.toDouble();
        final price = (rawPrice != null && rawPrice >= 0)
            ? rawPrice
            : (existing?.pricePerSqft ?? 0);
        linesById[id] = MaterialPricingLine(
          id: id,
          label: label,
          pricePerSqft: price,
        );
      }
    }
    final legacyRailings =
        linesById['railings_grills.default']?.pricePerSqft ??
        linesById['safety_grills.default']?.pricePerSqft ??
        0;
    for (final id in ['railings.default', 'safety_grills.default']) {
      if (!explicitLineIds.contains(id) && legacyRailings > 0) {
        final fallback = linesById[id]!;
        linesById[id] = MaterialPricingLine(
          id: id,
          label: fallback.label,
          pricePerSqft: legacyRailings,
        );
      }
    }

    final versionRaw = _intOr(data['pricingStructureVersion'], 2);
    final version = versionRaw < 2 ? 2 : versionRaw;

    return MaterialPricingDoc(
      pricingStructureVersion: version,
      baseInstallationFeePkr: base,
      linesById: linesById,
    );
  }

  double rateFor(String id) {
    final direct = linesById[id]?.pricePerSqft ?? 0;
    if (direct > 0) return direct;
    const legacyHub = 'safety_grills.default';
    const nextHub = 'railings_grills.default';
    if (id == nextHub) {
      return linesById[legacyHub]?.pricePerSqft ?? 0;
    }
    if (id == legacyHub) {
      return linesById[nextHub]?.pricePerSqft ?? 0;
    }
    if (id == 'railings.default' || id == 'safety_grills.default') {
      return linesById[nextHub]?.pricePerSqft ??
          linesById[legacyHub]?.pricePerSqft ??
          0;
    }
    return 0;
  }

  static double rectAreaSqFtFromFeet(double lengthFt, double heightFt) {
    if (lengthFt <= 0 || heightFt <= 0) return 0;
    return lengthFt * heightFt;
  }
}
