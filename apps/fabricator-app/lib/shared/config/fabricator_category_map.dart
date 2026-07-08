/// Centralized category definitions for fabricator estimate flows.
class FabricatorCategoryItem {
  const FabricatorCategoryItem({
    required this.id,
    required this.label,
    this.svgAsset,
    this.pngAsset,
    this.imageAsset,
    this.flowKind,
    this.flowLabel,
  });

  final String id;
  final String label;
  final String? svgAsset;
  final String? pngAsset;
  final String? imageAsset;
  final String? flowKind;
  final String? flowLabel;
}

class FabricatorWorkCategory {
  const FabricatorWorkCategory({
    required this.code,
    required this.label,
    required this.tradeType,
    required this.supportedEstimateFamilies,
  });

  final String code;
  final String label;
  final String tradeType;
  final List<String> supportedEstimateFamilies;
}

class FabricatorCategoryMap {
  const FabricatorCategoryMap._();

  static const aluminumUpvcGlassWorkCategory = FabricatorWorkCategory(
    code: 'FWC-1',
    label: 'Aluminum, uPVC & Glass',
    tradeType: 'aluminum_upvc',
    supportedEstimateFamilies: <String>[
      'windows',
      'wardrobe_panels_aluminum',
      'aluminum_panel',
    ],
  );

  static const steelAndIronWorkCategory = FabricatorWorkCategory(
    code: 'FWC-2',
    label: 'Steel & Iron',
    tradeType: 'iron_steel',
    supportedEstimateFamilies: <String>[
      'railings_grills',
      'safety_grills',
      'railings',
      'main_gate',
    ],
  );

  static const woodWorkCategory = FabricatorWorkCategory(
    code: 'FWC-3',
    label: 'Wood',
    tradeType: 'wood',
    supportedEstimateFamilies: <String>['entrance_door', 'room_door'],
  );

  static const ceilingsWorkCategory = FabricatorWorkCategory(
    code: 'FWC-4',
    label: 'Ceilings',
    tradeType: 'ceilings',
    supportedEstimateFamilies: <String>['ceilings'],
  );

  static const workCategories = <FabricatorWorkCategory>[
    aluminumUpvcGlassWorkCategory,
    steelAndIronWorkCategory,
    woodWorkCategory,
    ceilingsWorkCategory,
  ];

  static const doorsAndGateMain = FabricatorCategoryItem(
    id: 'doors_gate',
    label: 'Doors & Gate',
    svgAsset: 'assets/images/fabricator_main_gate_icon.svg',
    pngAsset: 'assets/images/fabricator_main_gate_icon.png',
  );
  static const windowsMain = FabricatorCategoryItem(
    id: 'windows',
    label: 'Windows',
    svgAsset: 'assets/images/fabricator_windows_icon.svg',
  );
  static const railingsGrillsHubCategoryId = 'railings_grills';

  static const railingsGrillsMain = FabricatorCategoryItem(
    id: railingsGrillsHubCategoryId,
    label: 'Railings & Grills',
    svgAsset: 'assets/images/fabricator_safety_grills_icon.svg',
  );
  static const wardrobePanelsMain = FabricatorCategoryItem(
    id: 'wardrobe_panels',
    label: 'Wardrobe & Panels',
    svgAsset: 'assets/images/fabricator_wardrobes_panels_icon.svg',
  );
  static const spaceDesignerMain = FabricatorCategoryItem(
    id: 'space_designer',
    label: 'Space Designer',
    svgAsset: 'assets/images/fabricator_space_designer_icon.svg',
  );

  static const mainCategories = <FabricatorCategoryItem>[
    doorsAndGateMain,
    windowsMain,
    railingsGrillsMain,
    wardrobePanelsMain,
    spaceDesignerMain,
  ];

  static const mainGate = FabricatorCategoryItem(
    id: 'main_gate',
    label: 'Main Gate',
    svgAsset: 'assets/images/fabricator_main_gate_icon.svg',
    pngAsset: 'assets/images/fabricator_main_gate_icon.png',
    flowKind: 'mainGate',
    flowLabel: 'Main Gate',
  );
  static const entranceDoor = FabricatorCategoryItem(
    id: 'entrance_door',
    label: 'Entrance Door',
    svgAsset: 'assets/images/fabricator_entrance_door_icon.svg',
    flowKind: 'entranceDoor',
    flowLabel: 'Entrance Door',
  );
  static const roomDoor = FabricatorCategoryItem(
    id: 'room_door',
    label: 'Room Door',
    svgAsset: 'assets/images/fabricator_room_door_icon.svg',
    flowKind: 'roomDoor',
    flowLabel: 'Room Door',
  );

  static const doorsAndGateSubCategories = <FabricatorCategoryItem>[
    mainGate,
    entranceDoor,
    roomDoor,
  ];

  static const slidingWindow = FabricatorCategoryItem(
    id: 'sliding_window',
    label: 'Sliding',
    svgAsset: 'assets/images/SlidingWindowIcon.svg',
  );
  static const openHingedWindow = FabricatorCategoryItem(
    id: 'open_hinged_window',
    label: 'Open Hinged',
    svgAsset: 'assets/images/HingedWindowIcon.svg',
  );
  static const fixedWindow = FabricatorCategoryItem(
    id: 'fixed_window',
    label: 'Fixed',
    svgAsset: 'assets/images/FixedWindowIcon.svg',
  );

  static const windowsSubCategories = <FabricatorCategoryItem>[
    slidingWindow,
    openHingedWindow,
    fixedWindow,
  ];

  static const frontElevationItalian = FabricatorCategoryItem(
    id: 'front_italian',
    label: 'Italian',
    imageAsset: 'assets/images/front_elevation_italian.png',
  );
  static const frontElevationSpanish = FabricatorCategoryItem(
    id: 'front_spanish',
    label: 'Spanish',
    imageAsset: 'assets/images/front_elevation_spanish.png',
  );
  static const frontElevationVictorian = FabricatorCategoryItem(
    id: 'front_victorian',
    label: 'Victorian',
    imageAsset: 'assets/images/front_elevation_victorian.png',
  );
  static const frontElevationStraight = FabricatorCategoryItem(
    id: 'front_straight',
    label: 'Straight',
    imageAsset: 'assets/images/front_elevation_straight.png',
  );

  static const safetyGrillsFrontElevation = <FabricatorCategoryItem>[
    frontElevationItalian,
    frontElevationSpanish,
    frontElevationVictorian,
    frontElevationStraight,
  ];

  static const safetyStyleModern = FabricatorCategoryItem(
    id: 'style_modern',
    label: 'Modern',
  );
  static const safetyStyleTraditional = FabricatorCategoryItem(
    id: 'style_traditional',
    label: 'Traditional',
  );
  static const safetyStyleClassic = FabricatorCategoryItem(
    id: 'style_classic',
    label: 'Classic',
  );
  static const safetyStyleLuxury = FabricatorCategoryItem(
    id: 'style_luxury',
    label: 'Luxury',
  );

  static const safetyGrillsStyles = <FabricatorCategoryItem>[
    safetyStyleModern,
    safetyStyleTraditional,
    safetyStyleClassic,
    safetyStyleLuxury,
  ];

  static const kitchenWardrobe = FabricatorCategoryItem(
    id: 'kitchen_wardrobe',
    label: 'Kitchen Wardrobe',
    svgAsset: 'assets/images/fabricator_kitchen_wardrobe_icon.svg',
    flowKind: 'kitchenWardrobe',
    flowLabel: 'Kitchen Wardrobe',
  );
  static const clothingWardrobe = FabricatorCategoryItem(
    id: 'clothing_wardrobe',
    label: 'Clothing Wardrobe',
    svgAsset: 'assets/images/fabricator_clothing_wardrobe_icon.svg',
    flowKind: 'clothingWardrobe',
    flowLabel: 'Clothing Wardrobe',
  );
  static const aluminumPanel = FabricatorCategoryItem(
    id: 'aluminum_panel',
    label: 'Aluminum Panel',
    svgAsset: 'assets/images/fabricator_aluminium_panel_icon.svg',
    flowKind: 'aluminumPanel',
    flowLabel: 'Aluminum Panel',
  );

  static const wardrobePanelsSubCategories = <FabricatorCategoryItem>[
    aluminumPanel,
  ];

  static const spaceDesignerSubCategories = <FabricatorCategoryItem>[
    FabricatorCategoryItem(id: 'space_designer', label: 'Space Designer'),
  ];

  static FabricatorWorkCategory? workCategoryByCode(String? code) {
    final normalized = code?.trim().toUpperCase() ?? '';
    for (final category in workCategories) {
      if (category.code == normalized) {
        return category;
      }
    }
    return null;
  }

  static String labelForWorkCategoryCode(String? code) =>
      workCategoryByCode(code)?.label ?? (code?.trim() ?? '');

  static String tradeTypeForWorkCategoryCode(String? code) =>
      workCategoryByCode(code)?.tradeType ?? '';

  static List<String> supportedEstimateFamiliesForWorkCategoryCode(
    String? code,
  ) {
    final category = workCategoryByCode(code);
    return category == null
        ? const <String>[]
        : List<String>.from(category.supportedEstimateFamilies);
  }

  static String? workCategoryCodeForEstimateContext({
    String? scope,
    String? flowLabel,
    String? categoryId,
  }) {
    final normalizedScope = _normalizeCategoryToken(scope);
    final normalizedCategoryId = _normalizeCategoryToken(categoryId);
    final normalizedFlowLabel = _normalizeCategoryToken(flowLabel);

    if (_matchesAny(
      normalizedScope,
      normalizedCategoryId,
      values: aluminumUpvcGlassWorkCategory.supportedEstimateFamilies,
    )) {
      return aluminumUpvcGlassWorkCategory.code;
    }
    if ((normalizedScope == 'wardrobe panels' ||
            normalizedCategoryId == 'wardrobe panels') &&
        normalizedFlowLabel.contains('aluminum')) {
      return aluminumUpvcGlassWorkCategory.code;
    }
    if (normalizedFlowLabel.contains('aluminum panel') ||
        normalizedFlowLabel.contains('window')) {
      return aluminumUpvcGlassWorkCategory.code;
    }

    if (_matchesAny(
          normalizedScope,
          normalizedCategoryId,
          values: ceilingsWorkCategory.supportedEstimateFamilies,
        ) ||
        normalizedFlowLabel.contains('ceiling')) {
      return ceilingsWorkCategory.code;
    }

    if (_matchesAny(
          normalizedScope,
          normalizedCategoryId,
          values: woodWorkCategory.supportedEstimateFamilies,
        ) ||
        normalizedFlowLabel.contains('entrance door') ||
        normalizedFlowLabel.contains('room door')) {
      return woodWorkCategory.code;
    }

    if (_matchesAny(
          normalizedScope,
          normalizedCategoryId,
          values: steelAndIronWorkCategory.supportedEstimateFamilies,
        ) ||
        normalizedFlowLabel.contains('main gate') ||
        normalizedFlowLabel.contains('railing') ||
        normalizedFlowLabel.contains('safety grill')) {
      return steelAndIronWorkCategory.code;
    }

    return null;
  }

  static String _normalizeCategoryToken(String? value) {
    return value
            ?.trim()
            .toLowerCase()
            .replaceAll('&', 'and')
            .replaceAll('_', ' ')
            .replaceAll('-', ' ')
            .replaceAll(RegExp(r'\s+'), ' ') ??
        '';
  }

  static bool _matchesAny(
    String first,
    String second, {
    required List<String> values,
  }) {
    final normalizedValues = values.map(_normalizeCategoryToken).toSet();
    return normalizedValues.contains(first) ||
        normalizedValues.contains(second);
  }

  static Map<String, dynamic> toBackendDocument() {
    Map<String, dynamic> mapItem(FabricatorCategoryItem item) => {
      'id': item.id,
      'label': item.label,
      if (item.flowKind != null) 'flowKind': item.flowKind,
      if (item.flowLabel != null) 'flowLabel': item.flowLabel,
    };

    return {
      'version': 5,
      'mainCategories': mainCategories.map(mapItem).toList(),
      'fabricatorWorkCategories': workCategories
          .map(
            (category) => {
              'code': category.code,
              'label': category.label,
              'tradeType': category.tradeType,
              'supportedEstimateFamilies': category.supportedEstimateFamilies,
            },
          )
          .toList(),
      'subCategories': {
        'doors_gate': doorsAndGateSubCategories.map(mapItem).toList(),
        'windows': windowsSubCategories.map(mapItem).toList(),
        'safety_grills_front_elevation': <Map<String, dynamic>>[],
        'safety_grills_styles': <Map<String, dynamic>>[],
        'wardrobe_panels': wardrobePanelsSubCategories.map(mapItem).toList(),
        'space_designer': spaceDesignerSubCategories.map(mapItem).toList(),
      },
      'window_estimate': {
        'upvc': {
          'materialType': ['UPVC'],
          'materialOrigin': ['Belgium', 'Germany', 'Turkey', 'India'],
          'windowType': windowsSubCategories.map((e) => e.label).toList(),
          'mesh': ['Yes', 'No'],
          'panelsCount': {
            'input': 'stepper',
            'decrement': '-',
            'increment': '+',
            'minimum': 1,
            'description': '1 panel, 2 panel, 3 panel and so on',
          },
          'glazing': ['Single Glaze', 'Double Glaze'],
          'georgianBar': ['Yes', 'No'],
          'frameWidth': ['60mm', '70mm', '80mm'],
          'frameColor': ['White', 'Black', 'Grey', 'Wooden'],
          'glassType': ['Tempered', 'Laminated', 'Tinted'],
          'glassColor': ['White', 'Black', 'Grey', 'Wooden'],
          'glassThickness': ['60mm', '50mm', '40mm'],
        },
        'aluminum': {
          'materialType': ['Aluminum'],
          'company': ['Chawla', 'Prime', 'Alco'],
          'windowType': windowsSubCategories.map((e) => e.label).toList(),
          'mesh': ['Yes', 'No'],
          'panelsCount': {
            'input': 'stepper',
            'decrement': '-',
            'increment': '+',
            'minimum': 1,
            'description': '1 panel, 2 panel, 3 panel and so on',
          },
          'glazing': ['Single Glaze', 'Double Glaze'],
          'georgianBar': ['Yes', 'No'],
          'frameWidth': ['60mm', '70mm', '80mm'],
          'frameColor': ['White', 'Black', 'Grey', 'Wooden'],
          'glassType': ['Tempered', 'Laminated', 'Tinted'],
          'glassColor': ['White', 'Black', 'Grey', 'Wooden'],
          'glassThickness': ['60mm', '50mm', '40mm'],
          'gauge': {
            'singleGlaze': ['0.9mm', '1.2mm', '1.6mm', '2.0mm'],
            'doubleGlaze': ['1.6mm', '2.0mm'],
          },
        },
      },
      'safety_grills': {'frontElevation': <String>[], 'style': <String>[]},
      'main_gate': {
        'entryUnder': 'Doors & Gate',
        'frontElevation': <String>[],
        'style': <String>[],
      },
      'wardrobe_panels': {
        'subCategories': wardrobePanelsSubCategories
            .map((e) => e.label)
            .toList(),
        'wardrobeStyles': <String>[],
        'includeAluminumPanelSelection': true,
      },
      'inspiration_gallery_tags': {
        'windowEstimate': {
          'upvc': {
            'materialType': ['UPVC'],
            'materialOrigin': ['Belgium', 'Germany', 'Turkey', 'India'],
            'windowType': windowsSubCategories.map((e) => e.label).toList(),
            'mesh': ['Yes', 'No'],
            'glazing': ['Single Glaze', 'Double Glaze'],
            'frameWidth': ['60mm', '70mm', '80mm'],
            'frameColor': ['White', 'Black', 'Grey', 'Wooden'],
            'glassType': ['Tempered', 'Laminated', 'Tinted'],
            'glassColor': ['White', 'Black', 'Grey', 'Wooden'],
            'glassThickness': ['60mm', '50mm', '40mm'],
          },
          'aluminum': {
            'materialType': ['Aluminum'],
            'company': ['Chawla', 'Prime', 'Alco'],
            'windowType': windowsSubCategories.map((e) => e.label).toList(),
            'mesh': ['Yes', 'No'],
            'glazing': ['Single Glaze', 'Double Glaze'],
            'frameWidth': ['60mm', '70mm', '80mm'],
            'frameColor': ['White', 'Black', 'Grey', 'Wooden'],
            'glassType': ['Tempered', 'Laminated', 'Tinted'],
            'glassColor': ['White', 'Black', 'Grey', 'Wooden'],
            'glassThickness': ['60mm', '50mm', '40mm'],
            'gauge': ['0.9mm', '1.2mm', '1.6mm', '2.0mm'],
          },
        },
        'safetyGrills': {'frontElevation': <String>[], 'style': <String>[]},
        'mainGate': {'frontElevation': <String>[], 'style': <String>[]},
        'wardrobePanels': {
          'subCategories': wardrobePanelsSubCategories
              .map((e) => e.label)
              .toList(),
          'styles': <String>[],
        },
      },
      'admin_tag_management': {
        'enabled': true,
        'version': 1,
        'editableScopes': {
          'windowEstimate': ['upvc', 'aluminum'],
          'safetyGrills': <String>[],
          'mainGate': <String>[],
          'wardrobePanels': ['subCategories'],
        },
        'customTags': {
          'windowEstimate': {'upvc': <String>[], 'aluminum': <String>[]},
          'safetyGrills': <String, dynamic>{},
          'mainGate': <String, dynamic>{},
          'wardrobePanels': <String, dynamic>{'subCategories': <String>[]},
        },
      },
    };
  }
}
