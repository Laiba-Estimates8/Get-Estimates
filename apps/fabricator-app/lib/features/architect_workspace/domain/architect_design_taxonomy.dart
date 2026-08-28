/// The seven canonical categories available when an Architect uploads a design.
///
/// The child labels mirror the existing public Inspiration Gallery taxonomy.
class ArchitectDesignCategory {
  const ArchitectDesignCategory({
    required this.id,
    required this.label,
    this.subcategories = const <ArchitectDesignSubcategory>[],
  });

  final String id;
  final String label;
  final List<ArchitectDesignSubcategory> subcategories;

  bool get hasSubcategories => subcategories.isNotEmpty;
}

class ArchitectDesignSubcategory {
  const ArchitectDesignSubcategory({required this.id, required this.label});

  final String id;
  final String label;
}

class ArchitectDesignTaxonomy {
  const ArchitectDesignTaxonomy._();

  static const _doorSubcategories = <ArchitectDesignSubcategory>[
    ArchitectDesignSubcategory(id: 'main_gate', label: 'Main Gates'),
    ArchitectDesignSubcategory(id: 'entrance_door', label: 'Entrance Doors'),
    ArchitectDesignSubcategory(id: 'room_door', label: 'Room Doors'),
  ];

  static const _railingSubcategories = <ArchitectDesignSubcategory>[
    ArchitectDesignSubcategory(id: 'railings', label: 'Railings'),
    ArchitectDesignSubcategory(id: 'safety_grills', label: 'Safety Grills'),
  ];

  static const _wardrobeSubcategories = <ArchitectDesignSubcategory>[
    ArchitectDesignSubcategory(
      id: 'kitchen_wardrobes',
      label: 'Kitchen Cabinets',
    ),
    ArchitectDesignSubcategory(
      id: 'clothing_wardrobes',
      label: 'Clothing Wardrobe',
    ),
    ArchitectDesignSubcategory(
      id: 'aluminium_panels',
      label: 'Wardrobe Panels',
    ),
  ];

  static const _roomSubcategories = <ArchitectDesignSubcategory>[
    ArchitectDesignSubcategory(id: 'kitchen', label: 'Kitchen'),
    ArchitectDesignSubcategory(id: 'living_room', label: 'Living Room'),
    ArchitectDesignSubcategory(id: 'bedroom', label: 'Bedroom'),
    ArchitectDesignSubcategory(id: 'home_office', label: 'Home Office'),
    ArchitectDesignSubcategory(id: 'bathroom', label: 'Bathroom'),
    ArchitectDesignSubcategory(id: 'dining_room', label: 'Dining Room'),
    ArchitectDesignSubcategory(id: 'study_room', label: 'Study Room'),
    ArchitectDesignSubcategory(id: 'restaurant', label: 'Restaurant'),
    ArchitectDesignSubcategory(id: 'gaming_room', label: 'Gaming Room'),
    ArchitectDesignSubcategory(id: 'office', label: 'Office'),
    ArchitectDesignSubcategory(id: 'attic', label: 'Attic'),
    ArchitectDesignSubcategory(id: 'toilet', label: 'Toilet'),
  ];

  static const _windowSubcategories = <ArchitectDesignSubcategory>[
    ArchitectDesignSubcategory(id: 'sliding_window', label: 'Sliding'),
    ArchitectDesignSubcategory(id: 'open_hinged_window', label: 'Open Hinged'),
    ArchitectDesignSubcategory(id: 'fixed_window', label: 'Fixed'),
  ];

  static const _architectureSubcategories = <ArchitectDesignSubcategory>[
    ArchitectDesignSubcategory(id: '5_marla', label: '5 Marla'),
    ArchitectDesignSubcategory(id: '8_marla', label: '8 Marla'),
    ArchitectDesignSubcategory(id: '10_marla', label: '10 Marla'),
    ArchitectDesignSubcategory(id: '1_kanal', label: '1 Kanal'),
    ArchitectDesignSubcategory(id: '2_kanal', label: '2 Kanal'),
  ];

  static const categories = <ArchitectDesignCategory>[
    ArchitectDesignCategory(
      id: 'doors_gate',
      label: 'Doors & Gate',
      subcategories: _doorSubcategories,
    ),
    ArchitectDesignCategory(
      id: 'windows',
      label: 'Windows',
      subcategories: _windowSubcategories,
    ),
    ArchitectDesignCategory(
      id: 'railings_and_grills',
      label: 'Railings & Grills',
      subcategories: _railingSubcategories,
    ),
    ArchitectDesignCategory(
      id: 'wardrobe_panels',
      label: 'Wardrobe & Panels',
      subcategories: _wardrobeSubcategories,
    ),
    ArchitectDesignCategory(
      id: 'space_designer',
      label: 'Space Designer',
      subcategories: _roomSubcategories,
    ),
    ArchitectDesignCategory(
      id: 'ceilings',
      label: 'Ceilings',
      subcategories: _roomSubcategories,
    ),
    ArchitectDesignCategory(
      id: 'architecture',
      label: 'Architecture',
      subcategories: _architectureSubcategories,
    ),
  ];

  static ArchitectDesignCategory? categoryById(String? id) {
    final normalized = id?.trim().toLowerCase() ?? '';
    for (final category in categories) {
      if (category.id == normalized) return category;
    }
    return null;
  }
}
