import 'package:app/features/inspiration_gallery/domain/support/fabricator_category_tag_contract.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FabricatorCategoryTagContract', () {
    test('maps all twelve direct category IDs to their own routes', () {
      const categoryIds = {
        'main_gate',
        'entrance_door',
        'room_door',
        'windows',
        'railings',
        'safety_grills',
        'kitchen_cabinets',
        'clothing_wardrobe',
        'wardrobe_panels',
        'space_designer',
        'ceilings',
        'architecture',
      };

      for (final categoryId in categoryIds) {
        expect(
          FabricatorCategoryTagContract.promotedRouteId(categoryId, ''),
          categoryId,
          reason: '$categoryId must remain a direct gallery category',
        );
        expect(
          FabricatorCategoryTagContract.matchesCategory(
            categoryId: categoryId,
            subCategoryId: '',
            tags: const [],
            expectedCategoryId: categoryId,
          ),
          isTrue,
          reason: '$categoryId must match its Fabricator gallery filter',
        );
      }
    });

    test('maps legacy grouped records to direct categories', () {
      expect(
        FabricatorCategoryTagContract.promotedRouteId(
          'doors_gate',
          'entrance_door',
        ),
        'entrance_door',
      );
      expect(
        FabricatorCategoryTagContract.promotedRouteId(
          'railings_grills',
          'safety_grills',
        ),
        'safety_grills',
      );
      expect(
        FabricatorCategoryTagContract.promotedRouteId(
          'wardrobe_panels',
          'kitchen_wardrobe',
        ),
        'kitchen_cabinets',
      );
      expect(
        FabricatorCategoryTagContract.promotedRouteId(
          'wardrobe_panels',
          'aluminum_panel',
        ),
        'wardrobe_panels',
      );
    });

    test('derives canonical category and filter tags', () {
      expect(
        FabricatorCategoryTagContract.derivedTags(
          categoryId: 'windows',
          subCategoryId: 'sliding_window',
        ),
        ['home_category:windows', 'window_type:sliding_window'],
      );
      expect(
        FabricatorCategoryTagContract.derivedTags(
          categoryId: 'space_designer',
          subCategoryId: 'living_room',
        ),
        ['home_category:space_designer', 'space_room:living_room'],
      );
      expect(
        FabricatorCategoryTagContract.derivedTags(
          categoryId: 'architecture',
          subCategoryId: '5_marla',
        ),
        ['exterior_plot:5_marla'],
      );
    });

    test('direct metadata cannot be overridden by a stale tag', () {
      expect(
        FabricatorCategoryTagContract.matchesCategory(
          categoryId: 'wardrobe_panels',
          subCategoryId: '',
          tags: const ['home_category:clothing_wardrobe'],
          expectedCategoryId: 'wardrobe_panels',
        ),
        isTrue,
      );
      expect(
        FabricatorCategoryTagContract.matchesCategory(
          categoryId: 'wardrobe_panels',
          subCategoryId: '',
          tags: const ['home_category:clothing_wardrobe'],
          expectedCategoryId: 'clothing_wardrobe',
        ),
        isFalse,
      );
    });

    test('canonical tags classify metadata-free compatibility records', () {
      expect(
        FabricatorCategoryTagContract.matchesCategory(
          categoryId: '',
          subCategoryId: '',
          tags: const ['home_category:safety_grills'],
          expectedCategoryId: 'safety_grills',
        ),
        isTrue,
      );
    });
  });
}
