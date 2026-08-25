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
    required this.pricingStructureVersion,
    required this.baseInstallationFeePkr,
    this.hardwarePkrSqft = 80,
    this.labourPkrSqft = 80,
    this.aluminumFrameDiscountPercent = 0,
    required this.linesById,
    required this.aluminumPanelHandleProfiles,
    required this.glassPricing,
    List<Map<String, dynamic>>? aluminumSectionPricesV2,
    List<Map<String, dynamic>>? aluminumColorAddonRowsV2,
    List<Map<String, dynamic>>? georgianBarRateRowsV2,
    List<Map<String, dynamic>>? glassRateRowsV2,
    Map<String, dynamic>? aluminumRates,
    Map<String, dynamic>? aluminumColorAddons,
    Map<String, dynamic>? upvcPricing,
    Map<String, double>? aluminumBrandDiscounts,
    this.meshSlidingPkrSqft = 0,
    this.meshZigzagHingedPkrSqft = 0,
    this.georgianBarPkrSqft = 0,
  }) : aluminumSectionPricesV2 =
           aluminumSectionPricesV2 ?? _defaultAluminumSectionPricesV2(),
       aluminumColorAddonRowsV2 =
           aluminumColorAddonRowsV2 ?? _defaultAluminumColorAddonRowsV2(),
       georgianBarRateRowsV2 =
           georgianBarRateRowsV2 ?? _defaultGeorgianBarRateRowsV2(),
       glassRateRowsV2 = glassRateRowsV2 ?? _defaultGlassRateRowsV2(),
       aluminumRates = aluminumRates ?? _defaultAluminumRates(),
       aluminumColorAddons =
           aluminumColorAddons ?? _defaultAluminumColorAddons(),
       upvcPricing = upvcPricing ?? _defaultUpvcPricing(),
       aluminumBrandDiscounts = aluminumBrandDiscounts ?? const {};

  final int pricingStructureVersion;
  final double baseInstallationFeePkr;
  final double hardwarePkrSqft;
  final double labourPkrSqft;

  /// Legacy aluminium discount used only when a brand-specific value is absent.
  ///
  /// It is read from `app_config/material_pricing` and intentionally defaults
  /// to zero when the pricing document does not define a percentage.
  final double aluminumFrameDiscountPercent;
  /// Brand-specific discounts applied to the complete aluminium subtotal.
  final Map<String, double> aluminumBrandDiscounts;
  final Map<String, MaterialPricingLine> linesById;

  /// V2 aluminum section pricing rows from the workbook.
  final List<Map<String, dynamic>> aluminumSectionPricesV2;

  /// V2 aluminum color add-on rows from the workbook.
  final List<Map<String, dynamic>> aluminumColorAddonRowsV2;

  /// V2 Georgian bar design rows keyed by Aluminum brand and design id.
  final List<Map<String, dynamic>> georgianBarRateRowsV2;

  /// V2 glass rows keyed by `glassCode`.
  final List<Map<String, dynamic>> glassRateRowsV2;

  /// Aluminum panels: handle profile → local|imported → PKR/sq ft.
  final Map<String, Map<String, double>> aluminumPanelHandleProfiles;

  /// Clear glass + glass color add-ons (nested maps, merged from Firestore).
  final Map<String, dynamic> glassPricing;

  /// Windows · Aluminum frame PKR/sq ft (brand → single|double → gauge key).
  final Map<String, dynamic> aluminumRates;

  /// Windows · Aluminum color finish add-on PKR/sq ft (finish id → single|double).
  final Map<String, dynamic> aluminumColorAddons;

  /// Windows · uPVC profile matrix PKR/sq ft (brand → single|double → profile → opening).
  final Map<String, dynamic> upvcPricing;

  /// Standard sliding-window mesh add-on PKR/sq ft.
  final double meshSlidingPkrSqft;

  /// Zigzag fly mesh add-on PKR/sq ft for hinged windows.
  final double meshZigzagHingedPkrSqft;

  /// Georgian Bar add-on applied per square foot of an Aluminum window.
  final double georgianBarPkrSqft;

  /// Line ids for UPVC window **legacy** sq ft rates (admin “Material pricing” module).
  /// Used when [upvcPricing] matrix lookup returns 0 (unknown profile / old data).
  static const String lineWindowsUpvcSingle = 'windows.upvc.single';
  static const String lineWindowsUpvcDouble = 'windows.upvc.double';
  static const String lineRailingsGrills = 'railings_grills.default';
  static const String lineRailings = 'railings.default';
  static const String lineSafetyGrills = 'safety_grills.default';
  static const String lineMainGates = 'main_gates.default';
  static const String lineCeilings = 'ceilings.default';
  static const String lineWardrobePanelsAluminum = 'wardrobe_panels.aluminum';

  static List<MaterialPricingLine> _defaultLines() {
    return const [
      MaterialPricingLine(
        id: lineWindowsUpvcSingle,
        label: 'Windows · UPVC · Single glazing (legacy fallback)',
        pricePerSqft: 2800,
      ),
      MaterialPricingLine(
        id: lineWindowsUpvcDouble,
        label: 'Windows · UPVC · Double glazing (legacy fallback)',
        pricePerSqft: 3200,
      ),
      MaterialPricingLine(
        id: lineRailings,
        label: 'Railings',
        pricePerSqft: 2160,
      ),
      MaterialPricingLine(
        id: lineSafetyGrills,
        label: 'Safety Grills',
        pricePerSqft: 2160,
      ),
      MaterialPricingLine(
        id: lineRailingsGrills,
        label: 'Railings & Grills (legacy fallback)',
        pricePerSqft: 2160,
      ),
      MaterialPricingLine(
        id: lineMainGates,
        label: 'Main Gates',
        pricePerSqft: 2160,
      ),
      MaterialPricingLine(
        id: lineCeilings,
        label: 'Ceilings',
        pricePerSqft: 2160,
      ),
      MaterialPricingLine(
        id: lineWardrobePanelsAluminum,
        label: 'Wardrobe Panels · Aluminum base',
        pricePerSqft: 2160,
      ),
    ];
  }

  /// Mirrors [apps/admin-panel/src/firebase/services.js] `defaultGlassPricing()`.
  static Map<String, dynamic> _defaultGlassPricing() {
    return {
      'clear': {
        'nonTampered': {
          'single': {'6mm': 245.0, '8mm': 420.0},
          'double': {
            '6_6_8sp_aluminum': 610.0,
            '6_6_10sp_upvc': 650.0,
            '6_8_10sp_upvc': 815.0,
          },
        },
        'tampered': {
          'single': {'6mm': 345.0, '8mm': 570.0},
          'double': {
            '6_6_8sp_aluminum': 750.0,
            '6_6_10sp_upvc': 800.0,
            '6_8_10sp_upvc': 1065.0,
          },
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
        '8mm': {
          'nonTampered': {
            'brown': 510.0,
            'green': 510.0,
            'blue': 630.0,
            'grey': 630.0,
          },
          'tampered': {
            'brown': 660.0,
            'green': 660.0,
            'blue': 780.0,
            'grey': 780.0,
          },
        },
      },
    };
  }

  static Map<String, Map<String, double>>
  _defaultAluminumPanelHandleProfiles() {
    return {
      'round_collar': {'local': 600.0, 'imported': 650.0},
      'straight_collar': {'local': 650.0, 'imported': 700.0},
      'straight_collar_lines': {'local': 700.0, 'imported': 750.0},
      'straight_collar_grains': {'local': 0.0, 'imported': 800.0},
    };
  }

  /// Defaults mirror [apps/admin-panel/src/firebase/services.js] `defaultAluminumRates`.
  static Map<String, dynamic> _defaultAluminumRates() {
    Map<String, double> sg(Map<String, double> m) =>
        m.map((k, v) => MapEntry(k, v.toDouble()));
    return {
      'chawla': {
        'single': sg({'0.9mm': 775, '1.2mm': 800, '1.6mm': 850, '2.0mm': 900}),
        'double': sg({'1.6mm': 1700, '2.0mm': 1820}),
      },
      'prime': {
        'single': sg({'0.9mm': 775, '1.2mm': 800, '1.6mm': 850, '2.0mm': 900}),
        'double': sg({'1.6mm': 1700, '2.0mm': 1820}),
      },
      'pak_alco': {
        'single': sg({'0.9mm': 750, '1.2mm': 775, '1.6mm': 820, '2.0mm': 875}),
        'double': sg({'1.6mm': 1600, '2.0mm': 1750}),
      },
      'alcon': {
        'single': sg({'0.9mm': 720, '1.2mm': 750, '1.6mm': 790, '2.0mm': 850}),
        'double': sg({'1.6mm': 1550, '2.0mm': 1650}),
      },
      'metallife': {
        'single': sg({'0.9mm': 720, '1.2mm': 750, '1.6mm': 790, '2.0mm': 850}),
        'double': sg({'1.6mm': 1550, '2.0mm': 1650}),
      },
      'metallex': {
        'single': sg({'0.9mm': 720, '1.2mm': 750, '1.6mm': 790, '2.0mm': 850}),
        'double': sg({'1.6mm': 1550, '2.0mm': 1650}),
      },
      'premium': {
        'single': sg({'0.9mm': 720, '1.2mm': 750, '1.6mm': 790, '2.0mm': 850}),
        'double': sg({'1.6mm': 1550, '2.0mm': 1650}),
      },
      'pak_altech': {
        'single': sg({'0.9mm': 720, '1.2mm': 750, '1.6mm': 790, '2.0mm': 850}),
        'double': sg({'1.6mm': 1550, '2.0mm': 1650}),
      },
    };
  }

  static Map<String, dynamic> _defaultAluminumColorAddons() {
    return {
      'wooden': {'single': 200.0, 'double': 300.0},
      'texture': {'single': 200.0, 'double': 300.0},
      'anodizing': {'single': 200.0, 'double': 300.0},
      // Wardrobe aluminum panel · imported handle finishes (overridable in admin).
      'wardrobe_black_anodize_panel': {'single': 200.0, 'double': 200.0},
      'wardrobe_rose_gold_anodize_panel': {'single': 220.0, 'double': 220.0},
      'wardrobe_golden_anodize_panel': {'single': 220.0, 'double': 220.0},
    };
  }

  static String _normalizeGlassColorId(dynamic raw) {
    final s = '$raw'.trim().toLowerCase();
    if (s.isEmpty || s == 'clear') return 'clear';
    const mercury = {
      'mercury brown': 'mercury_brown',
      'mercury green': 'mercury_green',
      'mercury blue': 'mercury_blue',
      'mercury grey': 'mercury_grey',
    };
    if (mercury.containsKey(s)) return mercury[s]!;
    if (s == 'black') return 'black';
    if (s == 'brown' || s == 'green' || s == 'blue' || s == 'grey') return s;
    return 'clear';
  }

  static String _glassCodeFromParts({
    required String glazing,
    required String temperedStatus,
    required String gauge,
    required String glassColor,
  }) {
    final g = glazing.toLowerCase().contains('double') ? 'DG' : 'SG';
    final t = temperedStatus.toLowerCase().startsWith('temp') ? 'T' : 'NT';
    final color = _normalizeGlassColorId(glassColor).toUpperCase();
    if (g == 'DG') return '$g-$t-668-$color';
    final compactGauge = gauge == '8mm' ? '8' : '6';
    return '$g-$t-$compactGauge-$color';
  }

  static List<Map<String, dynamic>> _defaultAluminumSectionPricesV2() {
    const brands = [
      {'id': 'chawla', 'label': 'Chawla'},
      {'id': 'prime', 'label': 'Prime'},
      {'id': 'pak_alco', 'label': 'PAK - Alco'},
      {'id': 'alcon', 'label': 'Alcon'},
      {'id': 'metallife', 'label': 'Metallife'},
      {'id': 'metallex', 'label': 'Metallex'},
      {'id': 'premium', 'label': 'Premium'},
      {'id': 'pak_altech', 'label': 'PAK - Altech'},
    ];
    const singleGauges = ['0.9mm', '1.2mm', '1.6mm', '2.0mm'];
    const doubleGauges = ['1.6mm', '2.0mm'];
    const singleGroups = <String, List<List<Object?>>>{
      'Sliding': [
        ['DC26', 'Outer/track section', '2*Width', 'WIDTH_2', 726, false],
        [
          'DC30',
          'Main sliding frame/sash',
          '4*Height+2*Width',
          'HEIGHT_4_WIDTH_2',
          616,
          false,
        ],
        [
          'M23',
          'Interlock/vertical member',
          '4*Height',
          'HEIGHT_4',
          354,
          false,
        ],
        ['M28', 'Shutter/member', '4*Height', 'HEIGHT_4', 431, false],
        ['M24', 'Horizontal member', '4*Width', 'WIDTH_4', 420, false],
        [
          'D29',
          'Beading/support',
          '4*Height+2*Width',
          'HEIGHT_4_WIDTH_2',
          274,
          false,
        ],
        ['M24A', 'Extra material', 'Manual', 'MANUAL', 0, true],
      ],
      'Fixed': [
        ['D42', 'Fixed frame', '2*(Width+Height)', 'PERIMETER', 218, false],
        [
          'D41',
          'Fixed bead/member',
          '2*(Width+Height)',
          'PERIMETER',
          125,
          false,
        ],
        ['D40', 'Optional/extra section', 'Manual', 'MANUAL', 0, true],
        ['D41 Extra', 'Extra material', 'Manual', 'MANUAL', 0, true],
      ],
      'Hinged': [
        [
          'D45A',
          'Hinged main sash/frame',
          '4*Height+4*Width',
          'HEIGHT_4_WIDTH_4',
          167,
          false,
        ],
        [
          'D50',
          'Hinged bead/member',
          '4*Height+2*Width',
          'HEIGHT_4_WIDTH_2',
          200,
          false,
        ],
        ['D46', 'Hinge/opening member', '2*Width', 'WIDTH_2', 328, false],
        ['D52', 'Optional/extra section', 'Manual', 'MANUAL', 134, true],
        ['D40', 'Optional/extra section', 'Manual', 'MANUAL', 156, true],
        ['D41', 'Optional/extra section', 'Manual', 'MANUAL', 67, true],
        ['D45A EXT', 'Extra material', 'Manual', 'MANUAL', 167, true],
      ],
    };
    const doubleGroups = <String, List<List<Object?>>>{
      'Sliding': [
        [
          'DG26/GSL1',
          'Double glaze outer/track',
          '2*(Width+Height)',
          'PERIMETER',
          804,
          false,
        ],
        [
          'DG23/GSL2',
          'Double glaze sash/member',
          '4*Height+2*Width',
          'HEIGHT_4_WIDTH_2',
          449,
          false,
        ],
        [
          'DG28/GSL4',
          'Double glaze vertical/member',
          '2*Height',
          'HEIGHT_2',
          390,
          false,
        ],
        [
          'DG29/GSL5',
          'Double glaze bead/support',
          '2*Height+Width',
          'HEIGHT_2_WIDTH_1',
          253,
          false,
        ],
      ],
      'Fixed': [
        [
          'DG26/GSL1',
          'Double glaze outer/track',
          '2*(Width+Height)',
          'PERIMETER',
          804,
          false,
        ],
        [
          'DG23/GSL2',
          'Double glaze sash/member',
          '4*Height+2*Width',
          'HEIGHT_4_WIDTH_2',
          449,
          false,
        ],
        [
          'DG28/GSL4',
          'Double glaze vertical/member',
          '2*Height',
          'HEIGHT_2',
          390,
          false,
        ],
        [
          'DG29/GSL5',
          'Double glaze bead/support',
          '2*Height+Width',
          'HEIGHT_2_WIDTH_1',
          253,
          false,
        ],
      ],
      'Hinged': [
        [
          'DG26/GSL1',
          'Double glaze outer/track',
          '2*(Width+Height)',
          'PERIMETER',
          804,
          false,
        ],
        [
          'DG23/GSL2',
          'Double glaze sash/member',
          '4*Height+2*Width',
          'HEIGHT_4_WIDTH_2',
          449,
          false,
        ],
        [
          'DG28/GSL4',
          'Double glaze vertical/member',
          '2*Height',
          'HEIGHT_2',
          390,
          false,
        ],
        [
          'DG29/GSL5',
          'Double glaze bead/support',
          '2*Height+Width',
          'HEIGHT_2_WIDTH_1',
          253,
          false,
        ],
      ],
    };
    final rows = <Map<String, dynamic>>[];
    for (final brand in brands) {
      for (final gauge in singleGauges) {
        for (final entry in singleGroups.entries) {
          for (final item in entry.value) {
            rows.add({
              'brandId': brand['id'],
              'brand': brand['label'],
              'glazing': 'Single Glaze',
              'gauge': gauge,
              'operation': entry.key,
              'sectionName': item[0],
              'sectionRole': item[1],
              'formulaRule': item[2],
              'formulaType': item[3],
              'sourcePricePerSqft': item[4],
              'pricePerSqft': item[4],
              'active': true,
              'requiresUserInput': item[5],
              'panelConfiguration': null,
              'notes': '',
            });
          }
        }
      }
      for (final gauge in doubleGauges) {
        for (final entry in doubleGroups.entries) {
          for (final item in entry.value) {
            rows.add({
              'brandId': brand['id'],
              'brand': brand['label'],
              'glazing': 'Double Glaze',
              'gauge': gauge,
              'operation': entry.key,
              'sectionName': item[0],
              'sectionRole': item[1],
              'formulaRule': item[2],
              'formulaType': item[3],
              'sourcePricePerSqft': item[4],
              'pricePerSqft': item[4],
              'active': true,
              'requiresUserInput': item[5],
              'panelConfiguration': null,
              'notes': '',
            });
          }
        }
      }
    }
    return rows;
  }

  static List<Map<String, dynamic>> _defaultAluminumColorAddonRowsV2() {
    const colors = [
      ['white', 'White', 'Standard Color'],
      ['black', 'Black', 'Standard Color'],
      ['silver', 'Silver', 'Standard Color'],
      ['champaign', 'Champaign', 'Standard Color'],
      ['wooden', 'wooden', 'Premium Addon'],
      ['texture', 'texture', 'Premium Addon'],
      ['black_anodizing', 'black anodizing', 'Premium Addon'],
    ];
    const brands = [
      {'id': 'chawla', 'label': 'Chawla'},
      {'id': 'prime', 'label': 'Prime'},
      {'id': 'pak_alco', 'label': 'PAK - Alco'},
      {'id': 'alcon', 'label': 'Alcon'},
      {'id': 'metallife', 'label': 'Metallife'},
      {'id': 'metallex', 'label': 'Metallex'},
      {'id': 'premium', 'label': 'Premium'},
      {'id': 'pak_altech', 'label': 'PAK - Altech'},
    ];
    final rows = <Map<String, dynamic>>[];
    for (final brand in brands) {
      for (final color in colors) {
        rows.add({
          'brandId': brand['id'],
          'brand': brand['label'],
          'addonId': color[0],
          'frameColorAddOn': color[1],
          'addonType': color[2],
          'priceType': 'PER_SFT',
          'sourcePriceValue': 0,
          'priceValue': 0,
          'active': true,
          'notes': '',
        });
      }
    }
    return rows;
  }

  static List<Map<String, dynamic>> _defaultGeorgianBarRateRowsV2() {
    const brands = [
      {'id': 'chawla', 'label': 'Chawla'},
      {'id': 'prime', 'label': 'Prime'},
      {'id': 'pak_alco', 'label': 'PAK - Alco'},
      {'id': 'alcon', 'label': 'Alcon'},
      {'id': 'metallife', 'label': 'Metallife'},
      {'id': 'metallex', 'label': 'Metallex'},
      {'id': 'premium', 'label': 'Premium'},
      {'id': 'pak_altech', 'label': 'PAK - Altech'},
    ];
    const designs = [
      {
        'id': 'grid_2x2',
        'label': '2 × 2',
        'formulaRule': 'Height+Width',
        'formulaType': 'HEIGHT_1_WIDTH_1',
      },
      {
        'id': 'grid_3x3',
        'label': '3 × 3',
        'formulaRule': '2*Height+2*Width',
        'formulaType': 'HEIGHT_2_WIDTH_2',
      },
      {
        'id': 'grid_2x3',
        'label': '2 × 3',
        'formulaRule': 'Height+2*Width',
        'formulaType': 'HEIGHT_1_WIDTH_2',
      },
      {
        'id': 'grid_3x2',
        'label': '3 × 2',
        'formulaRule': '2*Height+Width',
        'formulaType': 'HEIGHT_2_WIDTH_1',
      },
    ];
    return [
      for (final brand in brands)
        for (final design in designs)
          {
            'brandId': brand['id'],
            'brand': brand['label'],
            'designId': design['id'],
            'designLabel': design['label'],
            'formulaRule': design['formulaRule'],
            'formulaType': design['formulaType'],
            'sourcePricePerSqft': 0,
            'pricePerSqft': 0,
            'active': true,
            'notes': '',
          },
    ];
  }

  static List<Map<String, dynamic>> _defaultGlassRateRowsV2() {
    final rows = <Map<String, dynamic>>[];
    const colors6 = [
      ['clear', 'Clear'],
      ['brown', 'Brown'],
      ['green', 'Green'],
      ['blue', 'Blue'],
      ['grey', 'Grey'],
      ['mercury_brown', 'Mercury Brown'],
      ['mercury_green', 'Mercury Green'],
      ['mercury_blue', 'Mercury Blue'],
      ['mercury_grey', 'Mercury Grey'],
    ];
    const colors8 = [
      ['clear', 'Clear'],
      ['brown', 'Brown'],
      ['green', 'Green'],
      ['blue', 'Blue'],
      ['grey', 'Grey'],
    ];
    void pushRows({
      required String glazing,
      required String temperedStatus,
      required String gauge,
      required String colorGroup,
      required List<List<String>> colors,
      required double sourcePricePerSft,
    }) {
      for (final color in colors) {
        rows.add({
          'glassCode': _glassCodeFromParts(
            glazing: glazing,
            temperedStatus: temperedStatus,
            gauge: gauge,
            glassColor: color[0],
          ),
          'glazing': glazing,
          'temperedStatus': temperedStatus,
          'gauge': gauge,
          'glassColor': color[1],
          'colorGroup': colorGroup,
          'sourcePricePerSft': sourcePricePerSft,
          'pricePerSft': sourcePricePerSft,
          'active': true,
          'notes': '',
        });
      }
    }

    pushRows(
      glazing: 'Single Glaze',
      temperedStatus: 'Non-Tempered',
      gauge: '6mm',
      colorGroup: '6mm Color Addon',
      colors: colors6,
      sourcePricePerSft: 380,
    );
    pushRows(
      glazing: 'Single Glaze',
      temperedStatus: 'Non-Tempered',
      gauge: '8mm',
      colorGroup: '8mm Color Addon',
      colors: colors8,
      sourcePricePerSft: 0,
    );
    pushRows(
      glazing: 'Single Glaze',
      temperedStatus: 'Tempered',
      gauge: '6mm',
      colorGroup: '6mm Color Addon',
      colors: colors6,
      sourcePricePerSft: 380,
    );
    pushRows(
      glazing: 'Single Glaze',
      temperedStatus: 'Tempered',
      gauge: '8mm',
      colorGroup: '8mm Color Addon',
      colors: colors8,
      sourcePricePerSft: 0,
    );
    pushRows(
      glazing: 'Double Glaze',
      temperedStatus: 'Non-Tempered',
      gauge: '6mm + 6mm + 8mm spacer',
      colorGroup: 'Double Glaze',
      colors: const [
        ['clear', 'Clear'],
      ],
      sourcePricePerSft: 0,
    );
    pushRows(
      glazing: 'Double Glaze',
      temperedStatus: 'Tempered',
      gauge: '6mm + 6mm + 8mm spacer',
      colorGroup: 'Double Glaze',
      colors: const [
        ['clear', 'Clear'],
      ],
      sourcePricePerSft: 0,
    );

    return rows;
  }

  static int _intOr(dynamic raw, [int fallback = 0]) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw') ?? fallback;
  }

  static double? _doubleOr(dynamic raw) {
    if (raw is num) return raw.toDouble();
    return double.tryParse('$raw'.trim());
  }

  static List<Map<String, dynamic>> _listOfMaps(dynamic raw) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  static Map<String, dynamic> _upvcProfileRow(List<List<double>> rows) {
    return {
      '60mm': {
        'sliding': rows[0][0],
        'hinged': rows[0][1],
        'fixed': rows[0][2],
      },
      '70mm': {
        'sliding': rows[1][0],
        'hinged': rows[1][1],
        'fixed': rows[1][2],
      },
      '80mm': {
        'sliding': rows[2][0],
        'hinged': rows[2][1],
        'fixed': rows[2][2],
      },
    };
  }

  /// Defaults mirror admin `defaultUpvcPricing`.
  static Map<String, dynamic> _defaultUpvcPricing() {
    return {
      'belgium_deceuninck': {
        'single': _upvcProfileRow([
          [2155, 2555, 1655],
          [2355, 2755, 1855],
          [2655, 3055, 2155],
        ]),
        'double': _upvcProfileRow([
          [3200, 3700, 2700],
          [3700, 4000, 3000],
          [4200, 4500, 3700],
        ]),
      },
      'germany_veka': {
        'single': _upvcProfileRow([
          [1955, 2355, 1455],
          [2155, 2555, 1655],
          [2455, 2855, 1955],
        ]),
        'double': _upvcProfileRow([
          [3000, 3500, 2500],
          [3300, 3800, 2800],
          [4000, 4300, 3500],
        ]),
      },
      'turkey_wintech': {
        'single': _upvcProfileRow([
          [1755, 2155, 1255],
          [1955, 2355, 1455],
          [2255, 2655, 1755],
        ]),
        'double': _upvcProfileRow([
          [2800, 3300, 2300],
          [3100, 3600, 2600],
          [3800, 4100, 3300],
        ]),
      },
      'china': {
        'single': _upvcProfileRow([
          [1555, 1955, 1055],
          [1755, 2155, 1255],
          [2055, 2455, 1555],
        ]),
        'double': _upvcProfileRow([
          [2600, 3100, 2100],
          [2900, 3400, 2400],
          [3600, 3900, 3100],
        ]),
      },
      'pakistan': {
        'single': _upvcProfileRow([
          [1355, 1755, 955],
          [1555, 1955, 1055],
          [1855, 2255, 1355],
        ]),
        'double': _upvcProfileRow([
          [2400, 2900, 1900],
          [2700, 3400, 2200],
          [3400, 3700, 2900],
        ]),
      },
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
      } else if (sv is String) {
        // Admin / Firestore may store decimals as strings in some paths.
        final n = double.tryParse(sv.trim());
        if (n != null && n >= 0) dst[e.key] = n;
      }
    }
  }

  static MaterialPricingDoc defaults() {
    final lines = _defaultLines();
    final gp = _deepCopyDyn(_defaultGlassPricing()) as Map<String, dynamic>;
    return MaterialPricingDoc(
      pricingStructureVersion: 2,
      baseInstallationFeePkr: 0,
      hardwarePkrSqft: 80,
      labourPkrSqft: 80,
      aluminumFrameDiscountPercent: 0,
      aluminumBrandDiscounts: _defaultAluminumBrandDiscounts(),
      linesById: {for (final l in lines) l.id: l},
      aluminumPanelHandleProfiles: _defaultAluminumPanelHandleProfiles(),
      glassPricing: gp,
      aluminumSectionPricesV2: _defaultAluminumSectionPricesV2(),
      aluminumColorAddonRowsV2: _defaultAluminumColorAddonRowsV2(),
      georgianBarRateRowsV2: _defaultGeorgianBarRateRowsV2(),
      glassRateRowsV2: _defaultGlassRateRowsV2(),
      aluminumRates:
          _deepCopyDyn(_defaultAluminumRates()) as Map<String, dynamic>,
      aluminumColorAddons:
          _deepCopyDyn(_defaultAluminumColorAddons()) as Map<String, dynamic>,
      upvcPricing: _deepCopyDyn(_defaultUpvcPricing()) as Map<String, dynamic>,
      meshSlidingPkrSqft: 750,
      meshZigzagHingedPkrSqft: 750,
      georgianBarPkrSqft: 0,
    );
  }

  static MaterialPricingDoc fromFirestore(Map<String, dynamic>? data) {
    final def = defaults();
    if (data == null) return def;

    final baseRaw = (data['baseInstallationFeePkr'] as num?)?.toDouble();
    final base = (baseRaw != null && baseRaw >= 0)
        ? baseRaw
        : def.baseInstallationFeePkr;
    final hardwareRaw = (data['hardwarePkrSqft'] as num?)?.toDouble();
    final hardware = (hardwareRaw != null && hardwareRaw >= 0)
        ? hardwareRaw
        : def.hardwarePkrSqft;
    final labourRaw = (data['labourPkrSqft'] as num?)?.toDouble();
    final labour = (labourRaw != null && labourRaw >= 0)
        ? labourRaw
        : def.labourPkrSqft;
    final discountRaw = _doubleOr(
      data['aluminumFrameDiscountPercent'] ??
          data['companyDiscountPercent'] ??
          data['discountPercent'],
    );
    final aluminumFrameDiscountPercent =
        (discountRaw != null && discountRaw >= 0)
        ? discountRaw.clamp(0, 100).toDouble()
        : def.aluminumFrameDiscountPercent;
    final aluminumBrandDiscounts = <String, double>{
      ...def.aluminumBrandDiscounts,
    };
    final rawBrandDiscounts = data['aluminumBrandDiscounts'];
    if (rawBrandDiscounts is Map) {
      for (final entry in rawBrandDiscounts.entries) {
        final value = _doubleOr(entry.value);
        if (value != null && value >= 0) {
          aluminumBrandDiscounts[entry.key.toString().trim().toLowerCase()] =
              value.clamp(0, 100).toDouble();
        }
      }
    }
    if (aluminumBrandDiscounts.values.toSet().length <= 1) {
      aluminumBrandDiscounts
        ..clear()
        ..addAll(def.aluminumBrandDiscounts);
    }

    final map = Map<String, MaterialPricingLine>.from(def.linesById);
    final rawLines = data['lines'];
    final explicitLineIds = <String>{};
    if (rawLines is List) {
      for (final item in rawLines) {
        if (item is! Map) continue;
        final id = (item['id'] ?? '').toString().trim();
        if (id.isEmpty) continue;
        explicitLineIds.add(id);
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
    final legacyRailings =
        map[lineRailingsGrills]?.pricePerSqft ??
        map['safety_grills.default']?.pricePerSqft ??
        0;
    for (final id in [lineRailings, lineSafetyGrills]) {
      if (!explicitLineIds.contains(id) && legacyRailings > 0) {
        final fallback = map[id]!;
        map[id] = MaterialPricingLine(
          id: id,
          label: fallback.label,
          pricePerSqft: legacyRailings,
        );
      }
    }

    final gp = _deepCopyDyn(_defaultGlassPricing()) as Map<String, dynamic>;
    final rawG = data['glassPricing'];
    if (rawG is Map) {
      _mergeNumericTree(gp, Map<String, dynamic>.from(rawG));
    }

    final sectionRows = _listOfMaps(data['aluminumSectionPricesV2']);
    final addonRows = _listOfMaps(data['aluminumColorAddonRowsV2']);
    final georgianRows = _listOfMaps(data['georgianBarRateRowsV2']);
    final glassRows = _listOfMaps(data['glassRateRowsV2']);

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

    final ar = _deepCopyDyn(def.aluminumRates) as Map<String, dynamic>;
    final rawAr = data['aluminumRates'];
    if (rawAr is Map) {
      _mergeNumericTree(ar, Map<String, dynamic>.from(rawAr));
    }

    final ac = _deepCopyDyn(def.aluminumColorAddons) as Map<String, dynamic>;
    final rawAc = data['aluminumColorAddons'];
    if (rawAc is Map) {
      _mergeNumericTree(ac, Map<String, dynamic>.from(rawAc));
    }

    final up = _deepCopyDyn(def.upvcPricing) as Map<String, dynamic>;
    final rawUp = data['upvcPricing'];
    if (rawUp is Map) {
      _mergeNumericTree(up, Map<String, dynamic>.from(rawUp));
    }

    final meshRaw = (data['meshZigzagHingedPkrSqft'] as num?)?.toDouble();
    final mesh = (meshRaw != null && meshRaw >= 0)
        ? meshRaw
        : def.meshZigzagHingedPkrSqft;
    final slidingMeshRaw = (data['meshSlidingPkrSqft'] as num?)?.toDouble();
    final slidingMesh = (slidingMeshRaw != null && slidingMeshRaw >= 0)
        ? slidingMeshRaw
        : mesh;
    final georgianValue = data['georgianBarPkrSqft'];
    final georgianRaw = georgianValue is num
        ? georgianValue.toDouble()
        : double.tryParse('$georgianValue');
    final georgianBar = (georgianRaw != null && georgianRaw >= 0)
        ? georgianRaw
        : def.georgianBarPkrSqft;

    final versionRaw = _intOr(data['pricingStructureVersion'], 2);
    final version = versionRaw < 2 ? 2 : versionRaw;

    return MaterialPricingDoc(
      pricingStructureVersion: version,
      baseInstallationFeePkr: base,
      hardwarePkrSqft: hardware,
      labourPkrSqft: labour,
      aluminumFrameDiscountPercent: aluminumFrameDiscountPercent,
      aluminumBrandDiscounts: aluminumBrandDiscounts,
      linesById: map,
      aluminumPanelHandleProfiles: typedHandleProfiles.isEmpty
          ? def.aluminumPanelHandleProfiles
          : typedHandleProfiles,
      glassPricing: gp,
      aluminumSectionPricesV2: sectionRows.isEmpty
          ? def.aluminumSectionPricesV2
          : sectionRows,
      aluminumColorAddonRowsV2: addonRows.isEmpty
          ? def.aluminumColorAddonRowsV2
          : addonRows,
      georgianBarRateRowsV2: georgianRows.isEmpty
          ? def.georgianBarRateRowsV2
          : georgianRows,
      glassRateRowsV2: glassRows.isEmpty ? def.glassRateRowsV2 : glassRows,
      aluminumRates: ar,
      aluminumColorAddons: ac,
      upvcPricing: up,
      meshSlidingPkrSqft: slidingMesh,
      meshZigzagHingedPkrSqft: mesh,
      georgianBarPkrSqft: georgianBar,
    );
  }

  static Map<String, double> _defaultAluminumBrandDiscounts() => {
        'chawla': 3,
        'prime': 5,
        'pak_alco': 7,
        'alcon': 8,
        'metallife': 10,
        'metallex': 12,
        'premium': 15,
        'pak_altech': 6,
      };

  double aluminumDiscountPercentForBrand(String brandId) =>
      aluminumBrandDiscounts[brandId.trim().toLowerCase()] ??
      aluminumFrameDiscountPercent;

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
    if (id == lineRailings || id == lineSafetyGrills) {
      return linesById[nextHub]?.pricePerSqft ??
          linesById[legacyHub]?.pricePerSqft ??
          0;
    }
    return 0;
  }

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

  /// Reads a numeric leaf from [glassPricing] (used by windows + panels).
  double readGlassPricing(List<String> path, [double fallback = 0]) {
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
    return readGlassPricing(['clear', branch, 'single', '6mm']);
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
    return readGlassPricing(['colorAddons', '6mm', branch, cid]);
  }

  /// Window flow: clear glass PKR/sq ft from glazing + thickness + material.
  double windowClearGlassPkrSqft(String materialType, Map<String, dynamic> w) {
    final giRaw = w['glazing_index'];
    final g = giRaw is int ? giRaw : int.tryParse('$giRaw') ?? 0;
    final tempered = _isGlassTempered(w['glass_type']);
    final branch = tempered ? 'tampered' : 'nonTampered';
    final gt = (w['glass_thickness'] ?? '').toString().trim();
    final mat = materialType.toLowerCase();
    if (g == 0) {
      if (gt == '8mm') {
        return readGlassPricing(['clear', branch, 'single', '8mm']);
      }
      return readGlassPricing(['clear', branch, 'single', '6mm']);
    }
    if (g == 1) {
      if (mat == 'aluminum') {
        return readGlassPricing([
          'clear',
          branch,
          'double',
          '6_6_8sp_aluminum',
        ]);
      }
      final lower = gt.toLowerCase();
      if (lower.contains('8mm') &&
          lower.contains('10mm') &&
          lower.contains('6mm') &&
          lower.contains('+')) {
        return readGlassPricing(['clear', branch, 'double', '6_8_10sp_upvc']);
      }
      return readGlassPricing(['clear', branch, 'double', '6_6_10sp_upvc']);
    }
    return readGlassPricing(['clear', branch, 'single', '6mm']);
  }

  /// Window flow: tinted / mercury glass add-on (6mm or 8mm tree).
  double windowGlassColorAddonPkrSqft(Map<String, dynamic> w) {
    final cid = normalizeGlassColorId(w['glass_color']);
    if (cid == 'clear' || cid == 'black') return 0;
    final tempered = _isGlassTempered(w['glass_type']);
    final branch = tempered ? 'tampered' : 'nonTampered';
    final gt = (w['glass_thickness'] ?? '').toString().trim();
    if (gt == '8mm') {
      const allowed8 = {'brown', 'green', 'blue', 'grey'};
      if (!allowed8.contains(cid)) return 0;
      return readGlassPricing(['colorAddons', '8mm', branch, cid]);
    }
    return glassColorAddonPkrSqft(w);
  }

  double aluminumWindowFramePkrSqft(
    String brandId,
    int glazingIndex,
    String gaugeKey,
  ) {
    final gk = glazingIndex == 1 ? 'double' : 'single';
    final g = gaugeKey.trim();
    final brand = aluminumRates[brandId];
    if (brand is! Map) return 0;
    final byG = brand[gk];
    if (byG is! Map) return 0;
    final direct = byG[g];
    if (direct is num) return direct.toDouble();
    return 0;
  }

  double aluminumFinishAddonPkrSqft(String frameColorLabel, int glazingIndex) {
    final gk = glazingIndex == 1 ? 'double' : 'single';
    final id = switch (frameColorLabel.trim()) {
      'Wooden' => 'wooden',
      'Texture' => 'texture',
      'Black Anodize' => 'anodizing',
      _ => '',
    };
    if (id.isEmpty) return 0;
    final row = aluminumColorAddons[id];
    if (row is! Map) return 0;
    return (row[gk] as num?)?.toDouble() ?? 0;
  }

  double upvcWindowFramePkrSqft(
    String brandKey,
    int glazingIndex,
    String frameWidth,
    String openingKind,
  ) {
    final gk = glazingIndex == 1 ? 'double' : 'single';
    final fw = frameWidth.trim();
    final ok = openingKind.trim().toLowerCase();
    final brand = upvcPricing[brandKey];
    if (brand is! Map) return 0;
    final byG = brand[gk];
    if (byG is! Map) return 0;
    final byP = byG[fw];
    if (byP is! Map) return 0;
    final v = byP[ok];
    if (v is num) return v.toDouble();
    return 0;
  }

  /// PKR/sq ft from admin **lines** (`windows.upvc.single` / `windows.upvc.double`)
  /// when the [upvcPricing] matrix does not resolve (same module as [upvcWindowFramePkrSqft]).
  double upvcLegacyLineFramePkrSqft(int glazingIndex) {
    final id = glazingIndex == 1
        ? lineWindowsUpvcDouble
        : lineWindowsUpvcSingle;
    final r = rateFor(id);
    return r > 0 ? r : 0;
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

  /// PKR/sq ft add-on when handle is imported grains (index 3) and panel finish
  /// is an anodize option. Keys live under [aluminumColorAddons] in admin material pricing.
  double aluminumWardrobeImportedPanelFinishAddonPkrSqft(
    int? handleProfileIndex,
    String panelColorLabel,
  ) {
    if (handleProfileIndex != 3) return 0;
    final s = panelColorLabel.trim().toLowerCase();
    final addonKey = switch (s) {
      'black anodize' => 'wardrobe_black_anodize_panel',
      'rose gold anodize' => 'wardrobe_rose_gold_anodize_panel',
      'golden anodize' => 'wardrobe_golden_anodize_panel',
      _ => '',
    };
    if (addonKey.isEmpty) return 0;
    final row = aluminumColorAddons[addonKey];
    if (row is Map) {
      final v = row['single'] ?? row['double'];
      if (v is num) return v.toDouble();
    }
    final generic = aluminumColorAddons['anodizing'];
    if (generic is Map) {
      final v = generic['single'] ?? generic['double'];
      if (v is num) return v.toDouble();
    }
    return 0;
  }

  double aluminumWardrobePanelRatePkrSqft(Map<String, dynamic> panelDraft) {
    final rawHandle = panelDraft['handleProfileIndex'];
    final handleIndex = rawHandle is num
        ? rawHandle.round()
        : int.tryParse('${rawHandle ?? ''}');
    final glassType = (panelDraft['glassType'] ?? '').toString().trim();
    final glassColor = (panelDraft['glassColor'] ?? '').toString().trim();
    final panelColor = (panelDraft['panelColor'] ?? '').toString().trim();
    final glassInput = <String, dynamic>{
      'glass_type': glassType.isEmpty ? 'Non Tempered' : glassType,
      'glass_color': glassColor.isEmpty ? 'Clear' : glassColor,
    };
    return rateFor(lineWardrobePanelsAluminum) +
        aluminumPanelHandleProfilePkrSqft(handleIndex) +
        clearGlassPkrSqft('aluminum', glassInput) +
        glassColorAddonPkrSqft(glassInput) +
        aluminumWardrobeImportedPanelFinishAddonPkrSqft(
          handleIndex,
          panelColor,
        );
  }

  double aluminumWardrobePanelsTotalPkr({
    required double perPanelAreaSqFt,
    required int panelCount,
    required List<Map<String, dynamic>> panelDrafts,
  }) {
    if (perPanelAreaSqFt <= 0 || panelCount <= 0) return 0;
    var total = 0.0;
    for (var index = 0; index < panelCount; index++) {
      final draft = index < panelDrafts.length
          ? panelDrafts[index]
          : const <String, dynamic>{};
      total += perPanelAreaSqFt * aluminumWardrobePanelRatePkrSqft(draft);
    }
    return total;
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
