import 'package:app/features/inspiration_gallery/domain/support/homeowner_category_tag_contract.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HomeownerCategoryTagContract', () {
    test('derives canonical tags for legacy storage without parent tags', () {
      expect(
        HomeownerCategoryTagContract.derivedTags(
          categoryId: 'wardrobe_panels',
          subCategoryId: 'kitchen_wardrobe',
        ),
        ['home_category:kitchen_cabinets'],
      );
      expect(
        HomeownerCategoryTagContract.derivedTags(
          categoryId: 'wardrobe_panels',
          subCategoryId: 'aluminum_panel',
        ),
        ['home_category:wardrobe_panels'],
      );
    });

    test('direct category IDs map to the correct promoted routes', () {
      expect(
        HomeownerCategoryTagContract.promotedRouteId('main_gate', ''),
        'main_gate',
      );
      expect(
        HomeownerCategoryTagContract.promotedRouteId('kitchen_cabinets', ''),
        'kitchen_wardrobe',
      );
      expect(
        HomeownerCategoryTagContract.promotedRouteId('wardrobe_panels', ''),
        'aluminum_panel',
      );
    });

    test('derives additional filter tags for top-level categories', () {
      expect(
        HomeownerCategoryTagContract.derivedTags(
          categoryId: 'windows',
          subCategoryId: 'sliding_window',
        ),
        ['home_category:windows', 'window_type:sliding_window'],
      );
      expect(
        HomeownerCategoryTagContract.derivedTags(
          categoryId: 'space_designer',
          subCategoryId: 'living_room',
        ),
        ['home_category:space_designer', 'space_room:living_room'],
      );
      expect(
        HomeownerCategoryTagContract.derivedTags(
          categoryId: 'ceilings',
          subCategoryId: 'bedroom',
        ),
        ['home_category:ceilings', 'ceiling_room:bedroom'],
      );
      expect(
        HomeownerCategoryTagContract.derivedTags(
          categoryId: 'architecture',
          subCategoryId: '10_marla',
        ),
        ['exterior_plot:10_marla'],
      );
    });

    test('structured metadata is authoritative over stale route tags', () {
      expect(
        HomeownerCategoryTagContract.matchesPromotedCategory(
          promotedCategoryId: 'aluminum_panel',
          categoryId: 'wardrobe_panels',
          subCategoryId: 'aluminum_panel',
          tags: const ['home_category:clothing_wardrobe'],
        ),
        isTrue,
      );
      expect(
        HomeownerCategoryTagContract.matchesPromotedCategory(
          promotedCategoryId: 'clothing_wardrobe',
          categoryId: 'wardrobe_panels',
          subCategoryId: 'aluminum_panel',
          tags: const ['home_category:clothing_wardrobe'],
        ),
        isFalse,
      );
    });

    test('legacy canonical tags remain readable when metadata is absent', () {
      expect(
        HomeownerCategoryTagContract.matchesPromotedCategory(
          promotedCategoryId: 'aluminum_panel',
          categoryId: '',
          subCategoryId: '',
          tags: const ['home_category:aluminum_panel'],
        ),
        isTrue,
      );
      expect(
        HomeownerCategoryTagContract.matchesPromotedCategory(
          promotedCategoryId: 'aluminum_panel',
          categoryId: 'wardrobe_panels',
          subCategoryId: '',
          tags: const ['home_category:wardrobe_panels'],
        ),
        isTrue,
      );
    });

    test(
      'standalone Wardrobe Panels metadata is visible without stored tags',
      () {
        expect(
          HomeownerCategoryTagContract.matchesPromotedCategory(
            promotedCategoryId: 'aluminum_panel',
            categoryId: 'wardrobe_panels',
            subCategoryId: '',
            tags: const [],
          ),
          isTrue,
        );
      expect(
        HomeownerCategoryTagContract.matchesPromotedCategory(
          promotedCategoryId: 'aluminum_panel',
          categoryId: 'wardrobe_panels',
          subCategoryId: 'modern_panel_style',
          tags: const [],
        ),
        isTrue,
        );
        expect(
          HomeownerCategoryTagContract.matchesPromotedCategory(
            promotedCategoryId: 'aluminum_panel',
            categoryId: 'wardrobe_panels',
            subCategoryId: 'clothing_wardrobe',
            tags: const [],
          ),
          isFalse,
        );
      },
    );
  });
}
