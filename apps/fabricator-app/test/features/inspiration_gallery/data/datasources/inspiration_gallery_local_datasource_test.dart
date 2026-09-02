import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime(2026, 7, 24, 12);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('returns a recently saved gallery snapshot', () async {
    final source = InspirationGalleryLocalDataSource(now: () => now);
    await source.saveCachedGalleryItems(<InspirationGalleryItemModel>[_item]);

    expect(await source.loadCachedGalleryItems(), hasLength(1));
  });

  test(
    'expires the gallery snapshot so newly published products can load',
    () async {
      var clock = now;
      final source = InspirationGalleryLocalDataSource(now: () => clock);
      await source.saveCachedGalleryItems(<InspirationGalleryItemModel>[_item]);
      clock = clock.add(const Duration(minutes: 6));

      expect(await source.loadCachedGalleryItems(), isEmpty);
      expect(
        await source.loadCachedGalleryItems(allowExpired: true),
        hasLength(1),
      );
    },
  );

  test('treats cache records without a timestamp as expired', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'inspiration.cachedGalleryItems.v4':
          InspirationGalleryItemModel.encodeList(<InspirationGalleryItemModel>[
            _item,
          ]),
    });
    final source = InspirationGalleryLocalDataSource(now: () => now);

    expect(await source.loadCachedGalleryItems(), isEmpty);
    expect(
      await source.loadCachedGalleryItems(allowExpired: true),
      hasLength(1),
    );
  });
}

const _item = InspirationGalleryItemModel(
  id: 'gallery-1',
  title: 'Sliding Window',
  tag: 'home_category:windows',
  allTags: <String>['home_category:windows', 'window_type:sliding'],
  displayTags: <String>['Sliding'],
  description: 'Window design',
  descriptionHtml: '',
  category: 'Windows',
  categoryId: 'windows',
  subCategory: 'Sliding',
  subCategoryId: 'sliding',
  imageUrl: 'https://example.com/window.jpg',
  fallbackImageUrl: '',
  galleryImageUrls: <String>['https://example.com/window.jpg'],
  productId: 'product-1',
);
