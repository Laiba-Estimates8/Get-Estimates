import 'package:app/shared/models/aluminum_company_options.dart';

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
    pngAsset: 'assets/icons_260715/main_gate.png',
    preserveSvgColors: true,
    tabIconScale: 1.22,
  );
  static const windowsMain = HomeOwnerCategoryItem(
    id: 'windows',
    label: 'Windows',
    svgAsset: 'assets/images/home_owner_windows_icon.svg',
    pngAsset: 'assets/icons_260715/window_wooden.png',
    preserveSvgColors: true,
  );

  /// Main taxonomy id for Railings & Grills (Firestore `categoryId`, admin routes).
  static const railingsGrillsHubCategoryId = 'railings_grills';

  /// Stored on older inspiration rows / payloads before hub id renamed.
  static const legacyRailingsGrillsHubCategoryId = 'safety_grills';

  static bool isRailingsGrillsHubCategoryId(String? raw) {
    final c = raw?.trim().toLowerCase() ?? '';
    return c == railingsGrillsHubCategoryId ||
        c == legacyRailingsGrillsHubCategoryId;
  }

  /// [bid_projects] `scope` for marketplace listings from this flow.
  static const railingsGrillsMarketplaceScope = 'railings_grills';

  static const railingsGrillsMain = HomeOwnerCategoryItem(
    id: railingsGrillsHubCategoryId,
    label: 'Railings & Grills',
    svgAsset: 'assets/images/home_owner_safety_grills_icon.svg',
    pngAsset: 'assets/icons_260715/railing_and_grills_outer.png',
    preserveSvgColors: true,
  );
  static const wardrobePanelsMain = HomeOwnerCategoryItem(
    id: 'wardrobe_panels',
    label: 'Wardrobe & Panels',
    svgAsset: 'assets/images/home_owner_wardrobes_panels_icon.svg',
    pngAsset: 'assets/icons_260715/wardrobe_and_panel_outer.png',
    preserveSvgColors: true,
  );
  static const spaceDesignerMain = HomeOwnerCategoryItem(
    id: 'space_designer',
    label: 'Space Designer',
    svgAsset: 'assets/images/home_owner_space_designer_icon.svg',
    pngAsset: 'assets/icons_260715/space_designer.png',
    preserveSvgColors: true,
  );
  static const ceilingsMain = HomeOwnerCategoryItem(
    id: 'ceilings',
    label: 'Ceilings',
    svgAsset: 'assets/images/home_owner_ceilings_icon.svg',
    pngAsset: 'assets/icons_260715/ceiling_outer.png',
    preserveSvgColors: true,
    // New asset fills the viewBox more than Space Designer; scale down to match visual weight.
    tabIconScale: 0.92,
  );

  /// Firestore / admin homeowner uploads (`categoryId: architecture`). Home grid still uses
  /// [homeThirdRowArchitecture] (`home_third_architecture`) to open the plot-size flow.
  static const architecturePlotIconSvg =
      'assets/images/home_owner_architecture_plot_icon.svg';

  static const architectureMain = HomeOwnerCategoryItem(
    id: 'architecture',
    label: 'Architecture',
    // svgAsset: architecturePlotIconSvg,
    pngAsset: 'assets/icons_260715/architecture.png',
    preserveSvgColors: false,
  );

  static const mainCategories = <HomeOwnerCategoryItem>[
    doorsAndGateMain,
    windowsMain,
    railingsGrillsMain,
    wardrobePanelsMain,
    spaceDesignerMain,
    ceilingsMain,
  ];

  /// Third row on [HomeOwnerInterfacePage] ([_navigateHomeQuickTab] indices 6–8).
  /// Architecture & Furnishing: JPEG rasters (528px, q95) decoded via [Image.asset] — avoids
  /// parsing multi-MB Illustrator SVGs on the UI thread which caused visible jank.
  static const homeThirdRowArchitecture = HomeOwnerCategoryItem(
    id: 'home_third_architecture',
    label: 'Architecture',
    svgAsset: 'assets/images/home_owner_architecture_icon.svg',
    pngAsset: 'assets/icons_260715/architecture.png',
    preserveSvgColors: true,
    tabIconScale: 1.22,
  );
  static const homeThirdRowFurnishing = HomeOwnerCategoryItem(
    id: 'home_third_furnishing',
    label: 'Furnishing',
    svgAsset: 'assets/images/home_owner_furnishing_icon.svg',
    pngAsset: 'assets/images/home_owner_furnishing_icon@3x.png',
    preserveSvgColors: true,
    tabIconScale: 1.22,
  );
  static const homeThirdRowMarbleTiles = HomeOwnerCategoryItem(
    id: 'home_third_marble_tiles',
    label: 'Marble & Tiles',
    svgAsset: 'assets/images/home_owner_marble_tiles_icon.svg',
    preserveSvgColors: true,
    tabIconScale: 1.12,
  );

  // Doors & Gate sub-categories
  static const mainGate = HomeOwnerCategoryItem(
    id: 'main_gate',
    label: 'Main Gates',
    // svgAsset: 'assets/images/home_owner_doors_gate_category_icon.svg',
    pngAsset: 'assets/icons_260715/main_gate.png',
    flowKind: 'mainGate',
    flowLabel: 'Main Gate',
    preserveSvgColors: true,
    tabIconScale: 1.22,
  );
  static const entranceDoor = HomeOwnerCategoryItem(
    id: 'entrance_door',
    label: 'Entrance Doors',
    // svgAsset: 'assets/images/home_owner_entrance_door_tile_icon.svg',
    pngAsset: 'assets/icons_260715/entrance_door.png',
    flowKind: 'entranceDoor',
    flowLabel: 'Entrance Door',
    preserveSvgColors: true,
  );
  static const roomDoor = HomeOwnerCategoryItem(
    id: 'room_door',
    label: 'Room Doors',
    // svgAsset: 'assets/images/home_owner_room_door_tile_icon.svg',
    pngAsset: 'assets/icons_260715/room_door.png',
    flowKind: 'roomDoor',
    flowLabel: 'Room Door',
    preserveSvgColors: true,
    tabIconScale: 1.48,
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

  // Railings & Grills sub-categories. The two lines under the [Railings &
  // Grills] hub are now first-class sub-categories (admin uploads land directly
  // under one of them); the in-app chooser also propagates a legacy
  // `railings_line:{railings|safety_grills}` tag for backward compatibility.
  static const railingsSub = HomeOwnerCategoryItem(
    id: 'railings',
    label: 'Railings',
    // svgAsset: 'assets/images/home_owner_safety_grills_icon.svg',
    pngAsset: 'assets/icons_260715/railings.png',
    flowKind: 'safetyGrills',
    flowLabel: 'Railings',
    preserveSvgColors: true,
    tabIconScale: 1.28,
  );
  static const safetyGrillsSub = HomeOwnerCategoryItem(
    id: 'safety_grills',
    label: 'Safety Grills',
    // svgAsset: 'assets/images/home_owner_safety_grills_tile_icon.svg',
    pngAsset: 'assets/icons_260715/grills.png',
    flowKind: 'safetyGrills',
    flowLabel: 'Safety Grills',
    preserveSvgColors: true,
  );

  static const railingsGrillsSubCategories = <HomeOwnerCategoryItem>[
    railingsSub,
    safetyGrillsSub,
  ];

  // Wardrobe & Panels sub-categories
  static const kitchenWardrobe = HomeOwnerCategoryItem(
    id: 'kitchen_wardrobe',
    label: 'Kitchen Cabinets',
    // svgAsset: 'assets/images/home_owner_kitchen_wardrobe_icon.svg',
    pngAsset: 'assets/icons_260715/kitchen_wardrobe.png',
    flowKind: 'kitchenWardrobe',
    flowLabel: 'Kitchen Cabinets',
    preserveSvgColors: true,
  );
  static const clothingWardrobe = HomeOwnerCategoryItem(
    id: 'clothing_wardrobe',
    label: 'Clothing Wardrobe',
    // svgAsset: 'assets/images/home_owner_clothing_wardrobe_icon.svg',
    pngAsset: 'assets/icons_260715/clothing_wardrobe.png',
    flowKind: 'clothingWardrobe',
    flowLabel: 'Clothing Wardrobe',
    preserveSvgColors: true,
  );
  static const aluminumPanel = HomeOwnerCategoryItem(
    id: 'aluminum_panel',
    label: 'Wardrobe Panels',
    // svgAsset: 'assets/images/home_owner_aluminium_panel_icon.svg',
    pngAsset: 'assets/icons_260715/aluminium_panel.png',
    flowKind: 'aluminumPanel',
    flowLabel: 'Wardrobe Panels',
    preserveSvgColors: true,
  );
  static const wardrobePanelsSubCategories = <HomeOwnerCategoryItem>[
    kitchenWardrobe,
    clothingWardrobe,
    aluminumPanel,
  ];

  static const homeownerMainCategories = <HomeOwnerCategoryItem>[
    mainGate,
    entranceDoor,
    roomDoor,
    windowsMain,
    railingsSub,
    safetyGrillsSub,
    kitchenWardrobe,
    clothingWardrobe,
    homeThirdRowFurnishing,
    aluminumPanel,
    spaceDesignerMain,
    homeThirdRowMarbleTiles,
    ceilingsMain,
    homeThirdRowArchitecture,
  ];

  /// Same room ids/labels as [ceilingsSubCategories]; Space Designer flows use `flowKind: spaceDesigner`.
  static List<HomeOwnerCategoryItem> get spaceDesignerSubCategories => [
    for (final c in ceilingsSubCategories)
      HomeOwnerCategoryItem(
        id: c.id,
        label: c.label,
        flowKind: 'spaceDesigner',
        flowLabel: c.flowLabel,
      ),
  ];

  /// Plot sizes for Architecture — mirrored on [HomeOwnerExteriorPlotSizesPage]
  /// (`exterior_plot:{id}` tags, admin defaults).
  static const architectureSubCategories = <HomeOwnerCategoryItem>[
    HomeOwnerCategoryItem(
      id: '5_marla',
      label: '5 Marla',
      flowKind: 'exteriorPlot',
      flowLabel: '5 Marla',
    ),
    HomeOwnerCategoryItem(
      id: '8_marla',
      label: '8 Marla',
      flowKind: 'exteriorPlot',
      flowLabel: '8 Marla',
    ),
    HomeOwnerCategoryItem(
      id: '10_marla',
      label: '10 Marla',
      flowKind: 'exteriorPlot',
      flowLabel: '10 Marla',
    ),
    HomeOwnerCategoryItem(
      id: '1_kanal',
      label: '1 Kanal',
      flowKind: 'exteriorPlot',
      flowLabel: '1 Kanal',
    ),
    HomeOwnerCategoryItem(
      id: '2_kanal',
      label: '2 Kanal',
      flowKind: 'exteriorPlot',
      flowLabel: '2 Kanal',
    ),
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
      'version': 10,
      'mainCategories': homeownerMainCategories.map(mapItem).toList(),
      'subCategories': {
        'doors_gate': doorsAndGateSubCategories.map(mapItem).toList(),
        'windows': windowsSubCategories.map(mapItem).toList(),
        railingsGrillsHubCategoryId: railingsGrillsSubCategories
            .map(mapItem)
            .toList(),
        'wardrobe_panels': wardrobePanelsSubCategories.map(mapItem).toList(),
        'space_designer': spaceDesignerSubCategories.map(mapItem).toList(),
        'architecture': architectureSubCategories.map(mapItem).toList(),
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
      'main_gate': {'entryUnder': 'Doors & Gate'},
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
        'version': 2,
        'editableScopes': {
          'windowEstimate': ['upvc', 'aluminum'],
          'wardrobePanels': ['subCategories'],
        },
        'customTags': {
          'windowEstimate': {'upvc': <String>[], 'aluminum': <String>[]},
          'wardrobePanels': <String, dynamic>{'subCategories': <String>[]},
        },
      },
    };
  }
}
