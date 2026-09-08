import 'package:app/shared/models/home_owner_category_map.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'production home taxonomy exposes exactly the approved 12 categories',
    () {
      final categories = HomeOwnerCategoryMap.homeownerMainCategories;

      expect(categories, hasLength(12));
      expect(
        categories.map((category) => category.id),
        orderedEquals(const [
          'main_gate',
          'entrance_door',
          'room_door',
          'windows',
          'railings',
          'safety_grills',
          'kitchen_wardrobe',
          'clothing_wardrobe',
          'aluminum_panel',
          'space_designer',
          'ceilings',
          'architecture',
        ]),
      );
      expect(
        categories.first.pngAsset,
        'assets/icons_260715/main_gate_homepage.png',
      );
    },
  );

  test(
    'production window contract is Aluminum-only and pricing compatible',
    () {
      final document = HomeOwnerCategoryMap.toBackendDocument();
      final estimate = document['window_estimate'] as Map<String, dynamic>;
      final aluminum = estimate['aluminum'] as Map<String, dynamic>;
      final panels = aluminum['panelsCount'] as Map<String, dynamic>;
      final tags =
          (document['inspiration_gallery_tags']
                  as Map<String, dynamic>)['windowEstimate']
              as Map<String, dynamic>;

      expect(estimate.keys, orderedEquals(const ['aluminum']));
      expect(tags.keys, orderedEquals(const ['aluminum']));
      expect(document.toString().toLowerCase(), isNot(contains('upvc')));
      expect(document.toString(), isNot(contains('frameWidth')));
      expect(panels['minimum'], 2);
      expect(panels['maximum'], 4);
      expect(panels['notApplicableTo'], contains('fixed_window'));
      expect(
        (aluminum['georgianBar'] as Map<String, dynamic>)['designs'],
        orderedEquals(const ['grid_2x2', 'grid_3x3', 'grid_2x3', 'grid_3x2']),
      );
    },
  );
}
