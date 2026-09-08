import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/inspiration_gallery/data/repositories/carousel_product_repository_impl.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_carousel_product_usecase.dart';
import 'package:app/features/inspiration_gallery/presentation/support/carousel_product_route_data.dart';

void main() {
  test(
    'standalone carousel resolves published gallery identity, original and rich description',
    () async {
      final reads = <String>[];
      final repo = CarouselProductRepositoryImpl(
        read: (collection, id) async {
          reads.add('$collection/$id');
          return {
            'title': 'Original title',
            'status': 'published',
            'descriptionText': 'Full description',
            'descriptionHtml': '<h2>Details</h2>',
            'originalImageUrl': 'https://example.com/original.jpg',
            'thumbnailUrl': 'https://example.com/thumbnails/small.webp',
          };
        },
      );
      final product = await LoadCarouselProductUseCase(repo)('gallery_real-id');
      final args = carouselProductRouteData(product);
      expect(reads, ['inspiration_gallery/real-id']);
      expect(args['designId'], 'real-id');
      expect(args['productId'], '');
      expect(args['previewImageUrl'], 'https://example.com/original.jpg');
      expect(args['descriptionHtml'], '<h2>Details</h2>');
      expect(args['description'], 'Full description');
    },
  );

  test(
    'linked SKU is resolved without substituting its ID for gallery identity',
    () async {
      final repo = CarouselProductRepositoryImpl(
        read: (collection, id) async => collection == 'inspiration_gallery'
            ? {
                'productId': 'sku',
                'description': 'Gallery description',
                'originalImageUrl': 'https://example.com/gallery.jpg',
              }
            : {
                'title': 'SKU title',
                'descriptionHtml': '<b>SKU details</b>',
                'imageUrls': ['https://example.com/sku.jpg'],
              },
      );
      final product = await repo.load('gallery_design');
      expect(product.designId, 'design');
      expect(product.productId, 'sku');
      expect(product.images, ['https://example.com/sku.jpg']);
      expect(product.description, 'Gallery description');
      expect(product.descriptionHtml, '<b>SKU details</b>');
    },
  );

  test('direct product carousel uses the original SKU document', () async {
    final repo = CarouselProductRepositoryImpl(
      read: (collection, id) async {
        expect(collection, 'products');
        expect(id, 'sku');
        return {'imageUrl': 'https://example.com/sku.jpg'};
      },
    );
    final product = await repo.load('product_sku');
    expect(product.designId, 'sku');
    expect(product.productId, 'sku');
  });

  test(
    'missing linked SKU cannot revive a removed product from gallery',
    () async {
      final repo = CarouselProductRepositoryImpl(
        read: (collection, id) async => collection == 'products'
            ? null
            : {
                'productId': 'removed-sku',
                'description': 'Gallery details',
                'originalImageUrl': 'https://example.com/original.jpg',
              },
      );
      await expectLater(repo.load('gallery_design'), throwsStateError);
    },
  );

  test('withdrawn linked SKU overrides the active gallery snapshot', () async {
    final repo = CarouselProductRepositoryImpl(
      read: (collection, id) async => collection == 'products'
          ? {'status': 'archived', 'imageUrl': 'https://example.com/old.jpg'}
          : {
              'status': 'active',
              'productId': 'sku',
              'imageUrl': 'https://example.com/gallery.jpg',
            },
    );
    await expectLater(repo.load('gallery_design'), throwsStateError);
  });

  test('linked permission failures do not expose gallery snapshot', () async {
    final repo = CarouselProductRepositoryImpl(
      read: (collection, id) async {
        if (collection == 'products') throw StateError('Access denied');
        return {
          'productId': 'sku',
          'imageUrl': 'https://example.com/gallery.jpg',
        };
      },
    );
    await expectLater(repo.load('gallery_design'), throwsStateError);
  });

  test(
    'unpublished or missing source cannot masquerade as a product',
    () async {
      for (final row in [
        null,
        {'status': 'draft'},
      ]) {
        final repo = CarouselProductRepositoryImpl(read: (_, _) async => row);
        await expectLater(repo.load('gallery_design'), throwsStateError);
      }
    },
  );

  test(
    'thumbnail-only and malformed sources fail instead of posing as originals',
    () async {
      final repo = CarouselProductRepositoryImpl(
        read: (_, _) async => {
          'imageUrls': [
            'https://example.com/o/carousel_thumbnails%2Fv1%2Fsmall.webp',
            'https://example.com/thumbnails/small.webp',
          ],
          'originalImageUrl': 'https://example.com/%broken',
        },
      );
      await expectLater(repo.load('gallery_design'), throwsStateError);
      await expectLater(repo.load('unscoped-id'), throwsFormatException);
    },
  );

  test('published image order and layout locks stay together', () async {
    final repo = CarouselProductRepositoryImpl(
      read: (_, _) async => {
        'imageUrls': [
          'https://example.com/front.jpg',
          'https://example.com/layout.jpg',
        ],
        'architectureImageKinds': ['front', 'layout'],
        'architectureLayoutLocked': [false, true],
      },
    );
    final product = await repo.load('gallery_design');
    expect(product.imageKinds, ['front', 'layout']);
    expect(product.imageLocks, [false, true]);
  });
}
