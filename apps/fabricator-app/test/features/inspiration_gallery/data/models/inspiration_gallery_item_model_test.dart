import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mapInspirationGalleryDocument', () {
    test('adds canonical tags for direct categories without exposing them', () {
      final item = mapInspirationGalleryDocument(
        const {
          'title': 'Smoke Glass Wardrobe Panels',
          'category': 'Wardrobe Panels',
          'categoryId': 'wardrobe_panels',
          'imageUrl': 'https://example.com/panels.jpg',
          'tags': ['Wardrobe Panels'],
          'targetApps': ['homeowner'],
        },
        documentId: 'panels-1',
        isProductDocument: false,
      );

      expect(item, isNotNull);
      expect(item!.allTags, contains('home_category:wardrobe_panels'));
      expect(item.displayTags, equals(['Wardrobe Panels']));
      expect(
        item.displayTags,
        isNot(contains('home_category:wardrobe_panels')),
      );
    });

    test('keeps architecture products and derives their plot tag', () {
      final item = mapInspirationGalleryDocument(
        const {
          'title': 'Ivory Villa',
          'category': 'Architecture',
          'categoryId': 'architecture',
          'subCategory': '5 Marla',
          'subCategoryId': '5_marla',
          'imageUrl': 'https://example.com/villa.jpg',
          'tags': ['Architecture'],
          'targetApps': ['homeowner'],
        },
        documentId: 'architecture-1',
        isProductDocument: false,
      );

      expect(item, isNotNull);
      expect(item!.allTags, contains('exterior_plot:5_marla'));
      expect(item.categoryId, 'architecture');
    });

    test('reads category tags separately from search keywords', () {
      final item = mapInspirationGalleryDocument(
        const {
          'title': 'Modern Window Safety Grill',
          'category': 'Grills',
          'categoryId': 'grills',
          'imageUrl': 'https://example.com/grill.jpg',
          'categoryTags': ['Safety Grill', 'CNC Safety Grill'],
          'searchKeywords': ['secure window design'],
          'targetApps': ['fabricator'],
        },
        documentId: 'grill-1',
        isProductDocument: false,
      );

      expect(item, isNotNull);
      expect(item!.displayTags, ['Safety Grill', 'CNC Safety Grill']);
      expect(item.allTags, contains('secure window design'));
      expect(item.allTags, contains('home_category:safety_grills'));
      expect(item.displayTags, isNot(contains('secure window design')));
    });
  });
}
