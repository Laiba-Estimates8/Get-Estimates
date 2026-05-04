import 'package:app/core/home_owner/aluminum_company_options.dart';

/// Centralized category definitions for Home Owner flows.
class HomeOwnerCategoryItem {
  const HomeOwnerCategoryItem({
    required this.id,
    required this.label,
    this.svgAsset,
    this.pngAsset,
    this.imageAsset,
    this.flowKind,
    this.flowLabel,
    /// When true, SVGs are drawn without a theme tint so embedded fills stay visible.
    this.preserveSvgColors = false,
    /// Home interface category grid only: scales the icon within the tile (1.0 = default).
    this.tabIconScale = 1.0,
  });

  final String id;
  final String label;
  final String? svgAsset;
  final String? pngAsset;
  final String? imageAsset;
  final String? flowKind;
  final String? flowLabel;
  final bool preserveSvgColors;
  final double tabIconScale;
}

class HomeOwnerCategoryMap {
  const HomeOwnerCategoryMap._();

  // Main categories
  static const doorsAndGateMain = HomeOwnerCategoryItem(
    id: 'doors_gate',
    label: 'Doors & Gate',
    svgAsset: 'assets/images/home_owner_doors_gate_category_icon.svg',
    pngAsset: null,
    preserveSvgColors: true,
    tabIconScale: 1.22,
  );
  static const windowsMain = HomeOwnerCategoryItem(
    id: 'windows',
    label: 'Windows',
    svgAsset: 'assets/images/home_owner_windows_icon.svg',
    preserveSvgColors: true,
  );
  static const safetyGrillsMain = HomeOwnerCategoryItem(
    id: 'safety_grills',
    label: 'Railings & Grills',
    svgAsset: 'assets/images/home_owner_safety_grills_icon.svg',
    preserveSvgColors: true,
  );
  static const wardrobePanelsMain = HomeOwnerCategoryItem(
    id: 'wardrobe_panels',
    label: 'Wardrobe & Panels',
    svgAsset: 'assets/images/home_owner_wardrobes_panels_icon.svg',
    preserveSvgColors: true,
  );
  static const spaceDesignerMain = HomeOwnerCategoryItem(
    id: 'space_designer',
    label: 'Space Designer',
    svgAsset: 'assets/images/home_owner_space_designer_icon.svg',
    preserveSvgColors: true,
  );
  static const ceilingsMain = HomeOwnerCategoryItem(
    id: 'ceilings',
    label: 'Ceilings',
    svgAsset: 'assets/images/home_owner_ceilings_icon.svg',
    preserveSvgColors: true,
    // New asset fills the viewBox more than Space Designer; scale down to match visual weight.
    tabIconScale: 0.92,
  );

  static const mainCategories = <HomeOwnerCategoryItem>[
    doorsAndGateMain,
    windowsMain,
    safetyGrillsMain,
    wardrobePanelsMain,
    spaceDesignerMain,
    ceilingsMain,
  ];

  // Doors & Gate sub-categories
  static const mainGate = HomeOwnerCategoryItem(
    id: 'main_gate',
    label: 'Main Gate',
    svgAsset: 'assets/images/home_owner_doors_gate_category_icon.svg',
    flowKind: 'mainGate',
    flowLabel: 'Main Gate',
    preserveSvgColors: true,
  );
  static const entranceDoor = HomeOwnerCategoryItem(
    id: 'entrance_door',
    label: 'Entrance Door',
    svgAsset: 'assets/images/home_owner_entrance_door_tile_icon.svg',
    flowKind: 'entranceDoor',
    flowLabel: 'Entrance Door',
    preserveSvgColors: true,
  );
  static const roomDoor = HomeOwnerCategoryItem(
    id: 'room_door',
    label: 'Room Door',
    svgAsset: 'assets/images/home_owner_room_door_tile_icon.svg',
    flowKind: 'roomDoor',
    flowLabel: 'Room Door',
    preserveSvgColors: true,
  );

  static const doorsAndGateSubCategories = <HomeOwnerCategoryItem>[
    mainGate,
    entranceDoor,
    roomDoor,
  ];

  // Windows sub-categories
  static const slidingWindow = HomeOwnerCategoryItem(
    id: 'sliding_window',
    label: 'Sliding',
    svgAsset: 'assets/images/SlidingWindowIcon.svg',
  );
  static const openHingedWindow = HomeOwnerCategoryItem(
    id: 'open_hinged_window',
    label: 'Open Hinged',
    svgAsset: 'assets/images/HingedWindowIcon.svg',
  );
  static const fixedWindow = HomeOwnerCategoryItem(
    id: 'fixed_window',
    label: 'Fixed',
    svgAsset: 'assets/images/FixedWindowIcon.svg',
  );

  static const windowsSubCategories = <HomeOwnerCategoryItem>[
    slidingWindow,
    openHingedWindow,
    fixedWindow,
  ];

  // Railings & Grills sub-categories
  static const frontElevationItalian = HomeOwnerCategoryItem(
    id: 'front_italian',
    label: 'Italian',
    imageAsset: 'assets/images/front_elevation_italian.png',
  );
  static const frontElevationSpanish = HomeOwnerCategoryItem(
    id: 'front_spanish',
    label: 'Spanish',
    imageAsset: 'assets/images/front_elevation_spanish.png',
  );
  static const frontElevationVictorian = HomeOwnerCategoryItem(
    id: 'front_victorian',
    label: 'Victorian',
    imageAsset: 'assets/images/front_elevation_victorian.png',
  );
  static const frontElevationStraight = HomeOwnerCategoryItem(
    id: 'front_straight',
    label: 'Straight',
    imageAsset: 'assets/images/front_elevation_straight.png',
  );

  static const safetyGrillsFrontElevation = <HomeOwnerCategoryItem>[
    frontElevationItalian,
    frontElevationSpanish,
    frontElevationVictorian,
    frontElevationStraight,
  ];

  static const safetyStyleModern = HomeOwnerCategoryItem(
    id: 'style_modern',
    label: 'Modern',
  );
  static const safetyStyleTraditional = HomeOwnerCategoryItem(
    id: 'style_traditional',
    label: 'Traditional',
  );
  static const safetyStyleClassic = HomeOwnerCategoryItem(
    id: 'style_classic',
    label: 'Classic',
  );
  static const safetyStyleLuxury = HomeOwnerCategoryItem(
    id: 'style_luxury',
    label: 'Luxury',
  );

  static const safetyGrillsStyles = <HomeOwnerCategoryItem>[
    safetyStyleModern,
    safetyStyleTraditional,
    safetyStyleClassic,
    safetyStyleLuxury,
  ];

  // Wardrobe & Panels sub-categories
  static const kitchenWardrobe = HomeOwnerCategoryItem(
    id: 'kitchen_wardrobe',
    label: 'Kitchen Wardrobe',
    svgAsset: 'assets/images/home_owner_kitchen_wardrobe_icon.svg',
    flowKind: 'kitchenWardrobe',
    flowLabel: 'Kitchen Wardrobe',
    preserveSvgColors: true,
  );
  static const clothingWardrobe = HomeOwnerCategoryItem(
    id: 'clothing_wardrobe',
    label: 'Clothing Wardrobe',
    svgAsset: 'assets/images/home_owner_clothing_wardrobe_icon.svg',
    flowKind: 'clothingWardrobe',
    flowLabel: 'Clothing Wardrobe',
    preserveSvgColors: true,
  );
  static const aluminumPanel = HomeOwnerCategoryItem(
    id: 'aluminum_panel',
    label: 'Aluminum Panel',
    svgAsset: 'assets/images/home_owner_aluminium_panel_icon.svg',
    flowKind: 'aluminumPanel',
    flowLabel: 'Aluminum Panel',
    preserveSvgColors: true,
  );

  static const wardrobePanelsSubCategories = <HomeOwnerCategoryItem>[
    kitchenWardrobe,
    clothingWardrobe,
    aluminumPanel,
  ];

  // Space Designer
  static const spaceDesignerSubCategories = <HomeOwnerCategoryItem>[
    HomeOwnerCategoryItem(id: 'space_designer', label: 'Space Designer'),
  ];

  /// Room types under Ceilings (Inspiration Gallery path: Ceilings → room → products).
  static const ceilingsSubCategories = <HomeOwnerCategoryItem>[
    HomeOwnerCategoryItem(
      id: 'kitchen',
      label: 'Kitchen',
      flowKind: 'ceilings',
      flowLabel: 'Kitchen',
    ),
    HomeOwnerCategoryItem(
      id: 'living_room',
      label: 'Living Room',
      flowKind: 'ceilings',
      flowLabel: 'Living Room',
    ),
    HomeOwnerCategoryItem(
      id: 'bedroom',
      label: 'Bedroom',
      flowKind: 'ceilings',
      flowLabel: 'Bedroom',
    ),
    HomeOwnerCategoryItem(
      id: 'home_office',
      label: 'Home Office',
      flowKind: 'ceilings',
      flowLabel: 'Home Office',
    ),
    HomeOwnerCategoryItem(
      id: 'bathroom',
      label: 'Bathroom',
      flowKind: 'ceilings',
      flowLabel: 'Bathroom',
    ),
    HomeOwnerCategoryItem(
      id: 'dining_room',
      label: 'Dining Room',
      flowKind: 'ceilings',
      flowLabel: 'Dining Room',
    ),
    HomeOwnerCategoryItem(
      id: 'study_room',
      label: 'Study Room',
      flowKind: 'ceilings',
      flowLabel: 'Study Room',
    ),
    HomeOwnerCategoryItem(
      id: 'restaurant',
      label: 'Restaurant',
      flowKind: 'ceilings',
      flowLabel: 'Restaurant',
    ),
    HomeOwnerCategoryItem(
      id: 'gaming_room',
      label: 'Gaming Room',
      flowKind: 'ceilings',
      flowLabel: 'Gaming Room',
    ),
    HomeOwnerCategoryItem(
      id: 'office',
      label: 'Office',
      flowKind: 'ceilings',
      flowLabel: 'Office',
    ),
    HomeOwnerCategoryItem(
      id: 'attic',
      label: 'Attic',
      flowKind: 'ceilings',
      flowLabel: 'Attic',
    ),
    HomeOwnerCategoryItem(
      id: 'toilet',
      label: 'Toilet',
      flowKind: 'ceilings',
      flowLabel: 'Toilet',
    ),
  ];

  static Map<String, dynamic> toBackendDocument() {
    Map<String, dynamic> mapItem(HomeOwnerCategoryItem item) => {
      'id': item.id,
      'label': item.label,
      if (item.flowKind != null) 'flowKind': item.flowKind,
      if (item.flowLabel != null) 'flowLabel': item.flowLabel,
    };

    return {
      'version': 3,
      'mainCategories': mainCategories.map(mapItem).toList(),
      'subCategories': {
        'doors_gate': doorsAndGateSubCategories.map(mapItem).toList(),
        'windows': windowsSubCategories.map(mapItem).toList(),
        'safety_grills_front_elevation': <Map<String, dynamic>>[],
        'safety_grills_styles': <Map<String, dynamic>>[],
        'wardrobe_panels': wardrobePanelsSubCategories.map(mapItem).toList(),
        'space_designer': spaceDesignerSubCategories.map(mapItem).toList(),
        'ceilings': ceilingsSubCategories.map(mapItem).toList(),
      },
      'window_estimate': {
        'upvc': {
          'materialType': ['UPVC'],
          'materialOrigin': [
            'Belgium (Decqunike)',
            'German (Veka)',
            'Turkey (Wintech)',
            'China',
            'Pakistan',
          ],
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
          'glassType': ['Non Tampered', 'Tampered'],
          'glassColor': ['White', 'Black', 'Grey', 'Wooden'],
          'glassThickness': ['60mm', '50mm', '40mm'],
        },
        'aluminum': {
          'materialType': ['Aluminum'],
          'company': [...kAluminumCompanyOptions],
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
          'glassType': ['Non Tampered', 'Tampered'],
          'glassColor': ['White', 'Black', 'Grey', 'Wooden'],
          'glassThickness': ['60mm', '50mm', '40mm'],
          'gauge': {
            'singleGlaze': ['0.9mm', '1.2mm', '1.6mm', '2.0mm'],
            'doubleGlaze': ['1.6mm', '2.0mm'],
          },
        },
      },
      'safety_grills': {
        'frontElevation': <String>[],
        'style': <String>[],
      },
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
            'materialOrigin': [
              'Belgium (Decqunike)',
              'German (Veka)',
              'Turkey (Wintech)',
              'China',
              'Pakistan',
            ],
            'windowType': windowsSubCategories.map((e) => e.label).toList(),
            'mesh': ['Yes', 'No'],
            'glazing': ['Single Glaze', 'Double Glaze'],
            'frameWidth': ['60mm', '70mm', '80mm'],
            'frameColor': ['White', 'Black', 'Grey', 'Wooden'],
            'glassType': ['Non Tampered', 'Tampered'],
            'glassColor': ['White', 'Black', 'Grey', 'Wooden'],
            'glassThickness': ['60mm', '50mm', '40mm'],
          },
          'aluminum': {
            'materialType': ['Aluminum'],
            'company': [...kAluminumCompanyOptions],
            'windowType': windowsSubCategories.map((e) => e.label).toList(),
            'mesh': ['Yes', 'No'],
            'glazing': ['Single Glaze', 'Double Glaze'],
            'frameWidth': ['60mm', '70mm', '80mm'],
            'frameColor': ['White', 'Black', 'Grey', 'Wooden'],
            'glassType': ['Non Tampered', 'Tampered'],
            'glassColor': ['White', 'Black', 'Grey', 'Wooden'],
            'glassThickness': ['60mm', '50mm', '40mm'],
            'gauge': ['0.9mm', '1.2mm', '1.6mm', '2.0mm'],
          },
        },
        'safetyGrills': {
          'frontElevation': <String>[],
          'style': <String>[],
        },
        'mainGate': {
          'frontElevation': <String>[],
          'style': <String>[],
        },
        'entranceDoor': {
          'frontElevation': <String>[],
          'style': <String>[],
        },
        'roomDoor': {
          'frontElevation': <String>[],
          'style': <String>[],
        },
        'wardrobePanels': {
          'subCategories': wardrobePanelsSubCategories
              .map((e) => e.label)
              .toList(),
          'styles': <String>[],
        },
      },
      // Backend-only block for React Admin Panel.
      // Admin can append custom tags without changing default taxonomy.
      'admin_tag_management': {
        'enabled': true,
        'version': 1,
        'editableScopes': {
          'windowEstimate': ['upvc', 'aluminum'],
          'safetyGrills': <String>[],
          'mainGate': <String>[],
          'entranceDoor': <String>[],
          'roomDoor': <String>[],
          'wardrobePanels': ['subCategories'],
        },
        'customTags': {
          'windowEstimate': {'upvc': <String>[], 'aluminum': <String>[]},
          'safetyGrills': <String, dynamic>{},
          'mainGate': <String, dynamic>{},
          'entranceDoor': <String, dynamic>{},
          'roomDoor': <String, dynamic>{},
          'wardrobePanels': <String, dynamic>{'subCategories': <String>[]},
        },
      },
    };
  }
}
