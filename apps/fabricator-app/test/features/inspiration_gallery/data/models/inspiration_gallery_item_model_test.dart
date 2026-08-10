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
          'categoryTags': ['Wardrobe Panels'],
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

    test('uses only admin-selected publish tags for visible filters', () {
      final item = mapInspirationGalleryDocument(
        const {
          'title': 'Published Gate',
          'category': 'Main Gates',
          'imageUrl': 'https://example.com/gate.jpg',
          'tags': ['**tags**', 'internal search phrase'],
          'searchKeywords': ['internal search phrase'],
          'categoryTags': ['Modern Gate', 'Sliding'],
          'displayTags': ['Modern Gate', 'Sliding'],
          'targetApps': ['fabricator'],
        },
        documentId: 'published-gate-1',
        isProductDocument: false,
      );

      expect(item, isNotNull);
      expect(item!.displayTags, ['Modern Gate', 'Sliding']);
      expect(item.displayTags, isNot(contains('**tags**')));
      expect(item.displayTags, isNot(contains('internal search phrase')));
    });

    test(
      'does not promote legacy search tags when publish tags are absent',
      () {
        final item = mapInspirationGalleryDocument(
          const {
            'title': 'Legacy Gate',
            'category': 'Main Gates',
            'imageUrl': 'https://example.com/legacy-gate.jpg',
            'tags': ['**tags**', 'legacy search phrase'],
            'targetApps': ['fabricator'],
          },
          documentId: 'legacy-gate-1',
          isProductDocument: false,
        );

        expect(item, isNotNull);
        expect(item!.displayTags, isEmpty);
      },
    );

    test(
      'normalizes legacy homeowner category metadata for Fabricator filters',
      () {
        final item = mapInspirationGalleryDocument(
          const {
            'title': 'Legacy Kitchen Design',
            'category': 'Wardrobe & Panels',
            'categoryId': 'wardrobe_panels',
            'subCategory': 'Kitchen Wardrobe',
            'imageUrl': 'https://example.com/kitchen.jpg',
            'categoryTags': ['Modern Kitchen'],
            'targetApps': ['homeowner'],
          },
          documentId: 'legacy-kitchen-1',
          isProductDocument: true,
        );

        expect(item, isNotNull);
        expect(item!.categoryId, 'kitchen_cabinets');
        expect(item.subCategoryId, 'kitchen_wardrobe');
        expect(item.allTags, contains('home_category:kitchen_cabinets'));
        expect(item.allTags, contains('Modern Kitchen'));
      },
    );

    test('slugifies human-readable category and subcategory values', () {
      final item = mapInspirationGalleryDocument(
        const {
          'title': 'Main Gate Design',
          'category': 'Main Gates',
          'subCategory': 'Main Gate',
          'imageUrl': 'https://example.com/gate.jpg',
          'targetApps': ['fabricator'],
        },
        documentId: 'main-gate-1',
        isProductDocument: false,
      );

      expect(item, isNotNull);
      expect(item!.categoryId, 'main_gate');
      expect(item.subCategoryId, 'main_gate');
      expect(item.allTags, contains('home_category:main_gate'));
    });
  });
}
