class FabricatorCategoryTagContract {
  const FabricatorCategoryTagContract._();

  static const canonicalHomeCategories = <String, String>{
    'main_gate': 'main_gate',
    'entrance_door': 'entrance_door',
    'room_door': 'room_door',
    'windows': 'windows',
    'railings': 'railings',
    'safety_grills': 'safety_grills',
    'kitchen_cabinets': 'kitchen_cabinets',
    'clothing_wardrobe': 'clothing_wardrobe',
    'wardrobe_panels': 'wardrobe_panels',
    'space_designer': 'space_designer',
    'ceilings': 'ceilings',
  };

  static const _legacyHomeCategoriesByRoute = <String, Set<String>>{
    'windows': {'windows'},
    'kitchen_cabinets': {'kitchen_wardrobe'},
    'wardrobe_panels': {'aluminum_panel'},
    'space_designer': {'space_designer'},
    'ceilings': {'ceilings'},
    'architecture': {'architecture'},
  };

  static String promotedRouteId(String categoryId, String subCategoryId) {
    final category = categoryId.trim().toLowerCase();
    final subCategory = subCategoryId.trim().toLowerCase();

    if (const {'grill', 'grills'}.contains(category)) return 'safety_grills';

    if (category == 'doors_gate' &&
        const {
          'main_gate',
          'entrance_door',
          'room_door',
        }.contains(subCategory)) {
      return subCategory;
    }
    if (const {'railings_grills', 'railings_and_grills'}.contains(category) &&
        const {'railings', 'safety_grills'}.contains(subCategory)) {
      return subCategory;
    }
    if (category == 'wardrobe_panels') {
      return switch (subCategory) {
        'kitchen_wardrobe' => 'kitchen_cabinets',
        'clothing_wardrobe' => 'clothing_wardrobe',
        'aluminum_panel' => 'wardrobe_panels',
        _ => 'wardrobe_panels',
      };
    }
    if (category == 'kitchen_wardrobe') return 'kitchen_cabinets';
    if (category == 'aluminum_panel') return 'wardrobe_panels';
    return category;
  }

  static Iterable<String> derivedTags({
    required String categoryId,
    required String subCategoryId,
  }) sync* {
    final category = categoryId.trim().toLowerCase();
    final subCategory = subCategoryId.trim().toLowerCase();
    final routeId = promotedRouteId(category, subCategory);
    final canonicalHomeCategory = canonicalHomeCategories[routeId];
    if (canonicalHomeCategory != null) {
      yield 'home_category:$canonicalHomeCategory';
    }

    if (category == 'windows' && subCategory.isNotEmpty) {
      yield 'window_type:$subCategory';
    } else if (category == 'space_designer' && subCategory.isNotEmpty) {
      yield 'space_room:$subCategory';
    } else if (category == 'ceilings' && subCategory.isNotEmpty) {
      yield 'ceiling_room:$subCategory';
    } else if (category == 'architecture' && subCategory.isNotEmpty) {
      yield 'exterior_plot:$subCategory';
    }
  }

  static bool matchesCategory({
    required String categoryId,
    required String subCategoryId,
    required Iterable<String> tags,
    required String expectedCategoryId,
  }) {
    final category = categoryId.trim().toLowerCase();
    final subCategory = subCategoryId.trim().toLowerCase();
    final expected = expectedCategoryId.trim().toLowerCase();

    if (category.isNotEmpty) {
      final routeId = promotedRouteId(category, subCategory);
      final unresolvedLegacyParent =
          routeId == category &&
          const {
            'doors_gate',
            'railings_grills',
            'railings_and_grills',
          }.contains(category);
      if (!unresolvedLegacyParent) return routeId == expected;
    }

    final acceptedTagIds = <String>{
      if (canonicalHomeCategories[expected] case final String canonical)
        canonical,
      ...?_legacyHomeCategoriesByRoute[expected],
    };
    return tags
        .map((tag) => tag.trim().toLowerCase())
        .any(
          (tag) =>
              tag.startsWith('home_category:') &&
              acceptedTagIds.contains(tag.substring('home_category:'.length)),
        );
  }
}
