/// Centralized category definitions for Home Owner flows.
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

class FabricatorCategoryMap {
  const FabricatorCategoryMap._();

  // Main categories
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
  static const safetyGrillsMain = FabricatorCategoryItem(
    id: 'safety_grills',
    label: 'Safety Grills',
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
    safetyGrillsMain,
    wardrobePanelsMain,
    spaceDesignerMain,
  ];

  // Doors & Gate sub-categories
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

  // Windows sub-categories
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

  // Safety Grills sub-categories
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

  // Wardrobe & Panels sub-categories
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
    kitchenWardrobe,
    clothingWardrobe,
    aluminumPanel,
  ];

  // Space Designer
  static const spaceDesignerSubCategories = <FabricatorCategoryItem>[
    FabricatorCategoryItem(id: 'space_designer', label: 'Space Designer'),
  ];

  static Map<String, dynamic> toBackendDocument() {
    Map<String, dynamic> mapItem(FabricatorCategoryItem item) => {
      'id': item.id,
      'label': item.label,
      if (item.flowKind != null) 'flowKind': item.flowKind,
      if (item.flowLabel != null) 'flowLabel': item.flowLabel,
    };

    return {
      'version': 2,
      'mainCategories': mainCategories.map(mapItem).toList(),
      'subCategories': {
        'doors_gate': doorsAndGateSubCategories.map(mapItem).toList(),
        'windows': windowsSubCategories.map(mapItem).toList(),
        'safety_grills_front_elevation': safetyGrillsFrontElevation
            .map(mapItem)
            .toList(),
        'safety_grills_styles': safetyGrillsStyles.map(mapItem).toList(),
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
      'safety_grills': {
        'frontElevation': safetyGrillsFrontElevation
            .map((e) => e.label)
            .toList(),
        'style': safetyGrillsStyles.map((e) => e.label).toList(),
      },
      'main_gate': {
        'entryUnder': 'Doors & Gate',
        'frontElevation': safetyGrillsFrontElevation
            .map((e) => e.label)
            .toList(),
        'style': safetyGrillsStyles.map((e) => e.label).toList(),
      },
      'wardrobe_panels': {
        'subCategories': wardrobePanelsSubCategories
            .map((e) => e.label)
            .toList(),
        'wardrobeStyles': safetyGrillsStyles.map((e) => e.label).toList(),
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
        'safetyGrills': {
          'frontElevation': safetyGrillsFrontElevation
              .map((e) => e.label)
              .toList(),
          'style': safetyGrillsStyles.map((e) => e.label).toList(),
        },
        'mainGate': {
          'frontElevation': safetyGrillsFrontElevation
              .map((e) => e.label)
              .toList(),
          'style': safetyGrillsStyles.map((e) => e.label).toList(),
        },
        'wardrobePanels': {
          'subCategories': wardrobePanelsSubCategories
              .map((e) => e.label)
              .toList(),
          'styles': safetyGrillsStyles.map((e) => e.label).toList(),
        },
      },
      // Backend-only block for React Admin Panel.
      // Admin can append custom tags without changing default taxonomy.
      'admin_tag_management': {
        'enabled': true,
        'version': 1,
        'editableScopes': {
          'windowEstimate': ['upvc', 'aluminum'],
          'safetyGrills': ['frontElevation', 'style'],
          'mainGate': ['frontElevation', 'style'],
          'wardrobePanels': ['subCategories', 'styles'],
        },
        'customTags': {
          'windowEstimate': {'upvc': <String>[], 'aluminum': <String>[]},
          'safetyGrills': {'frontElevation': <String>[], 'style': <String>[]},
          'mainGate': {'frontElevation': <String>[], 'style': <String>[]},
          'wardrobePanels': {'subCategories': <String>[], 'styles': <String>[]},
        },
      },
    };
  }
}
