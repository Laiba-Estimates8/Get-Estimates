class HomeownerCategoryTagContract {
  const HomeownerCategoryTagContract._();

  static const _canonicalHomeCategoryByRoute = <String, String>{
    'main_gate': 'main_gate',
    'entrance_door': 'entrance_door',
    'room_door': 'room_door',
    'windows': 'windows',
    'railings': 'railings',
    'safety_grills': 'safety_grills',
    'kitchen_wardrobe': 'kitchen_cabinets',
    'clothing_wardrobe': 'clothing_wardrobe',
    'aluminum_panel': 'wardrobe_panels',
    'space_designer': 'space_designer',
    'ceilings': 'ceilings',
  };

  static const _legacyHomeCategoriesByRoute = <String, Set<String>>{
    'windows': {'windows'},
    'kitchen_wardrobe': {'kitchen_wardrobe'},
    'aluminum_panel': {'aluminum_panel'},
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
    if (category == 'wardrobe_panels' &&
        const {
          'kitchen_wardrobe',
          'clothing_wardrobe',
          'aluminum_panel',
        }.contains(subCategory)) {
      return subCategory;
    }
    if (category == 'kitchen_cabinets') return 'kitchen_wardrobe';
    if (category == 'wardrobe_panels') return 'aluminum_panel';
    return category;
  }

  static Iterable<String> derivedTags({
    required String categoryId,
    required String subCategoryId,
  }) sync* {
    final category = categoryId.trim().toLowerCase();
    final subCategory = subCategoryId.trim().toLowerCase();
    final routeId = promotedRouteId(category, subCategory);
    final canonicalHomeCategory = _canonicalHomeCategoryByRoute[routeId];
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

  static bool matchesPromotedCategory({
    required String promotedCategoryId,
    required String categoryId,
    required String subCategoryId,
    required Iterable<String> tags,
  }) {
    final promoted = promotedCategoryId.trim().toLowerCase();
    final category = categoryId.trim().toLowerCase();
    final subCategory = subCategoryId.trim().toLowerCase();

    // Wardrobe Panels is now a standalone homeowner category. Older admin and
    // bot uploads can contain only `categoryId: wardrobe_panels` (without a
    // canonical tag or the legacy `aluminum_panel` subcategory). Treat that
    // explicit metadata as Wardrobe Panels while keeping the sibling wardrobe
    // routes isolated by their subcategory IDs.
    if (promoted == 'aluminum_panel' &&
        category == 'wardrobe_panels' &&
        subCategory != 'kitchen_wardrobe' &&
        subCategory != 'clothing_wardrobe') {
      return true;
    }

    if (category.isNotEmpty) {
      final routeId = promotedRouteId(category, subCategory);
      final groupedParentWithoutRecognizedChild =
          routeId == category &&
          const {
            'doors_gate',
            'railings_grills',
            'railings_and_grills',
            'wardrobe_panels',
          }.contains(category);
      if (!groupedParentWithoutRecognizedChild) return routeId == promoted;
    }

    final acceptedTagIds = <String>{
      if (_canonicalHomeCategoryByRoute[promoted] case final String canonical)
        canonical,
      ...?_legacyHomeCategoriesByRoute[promoted],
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
