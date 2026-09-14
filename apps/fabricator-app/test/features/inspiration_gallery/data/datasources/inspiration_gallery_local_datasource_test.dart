import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_feed_surface.dart';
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
    expect(await source.isGalleryCacheComplete(), isTrue);
  });

  test(
    'empty and private-image carousel caches trigger a fresh load',
    () async {
      final source = InspirationGalleryLocalDataSource(now: () => now);
      final privateItem = InspirationGalleryItemModel.fromJson({
        ..._item.toJson(),
        'imageUrl': 'https://example.com/private.jpg',
      });
      for (final items in [
        <InspirationGalleryItemModel>[],
        [privateItem],
      ]) {
        await source.saveCachedCarouselPage(
          InspirationFeedSurface.fabricator,
          items: items,
          totalCount: 100,
          nextCursor: 'stale',
          hasMore: true,
        );
        expect(
          await source.loadCachedCarouselPage(
            InspirationFeedSurface.fabricator,
          ),
          isNull,
        );
      }
    },
  );

  test(
    'withdrawals invalidate both carousels and survive stale writes',
    () async {
      final source = InspirationGalleryLocalDataSource();
      final event = source.watchWithdrawals().first;
      for (final surface in InspirationFeedSurface.values) {
        await source.saveCachedCarouselPage(
          surface,
          items: [_item],
          totalCount: 1,
          nextCursor: 'next',
          hasMore: true,
        );
      }
      await source.removePublishedDesign(_item.id);
      await event;
      for (final surface in InspirationFeedSurface.values) {
        await source.saveCachedCarouselPage(
          surface,
          items: [_item],
          totalCount: 1,
          nextCursor: 'next',
          hasMore: true,
        );
        final page = await InspirationGalleryLocalDataSource()
            .loadCachedCarouselPage(surface);
        expect(page, isNull);
      }
    },
  );

  test('marks a fast preview as incomplete', () async {
    final source = InspirationGalleryLocalDataSource(now: () => now);
    await source.saveCachedGalleryItems(<InspirationGalleryItemModel>[
      _item,
    ], isComplete: false);

    expect(await source.loadCachedGalleryItems(), hasLength(1));
    expect(await source.isGalleryCacheComplete(), isFalse);
  });

  test(
    'withdrawn designs cannot return from a stale refresh or restart',
    () async {
      final source = InspirationGalleryLocalDataSource(now: () => now);
      await source.saveCachedGalleryItems([_item]);
      final pending = source.saveCachedGalleryItems([_item]);
      await source.removePublishedDesign(_item.id);
      await pending;
      expect(await source.loadCachedGalleryItems(allowExpired: true), isEmpty);
      await source.saveCachedGalleryItems([_item]);
      final reopened = InspirationGalleryLocalDataSource(now: () => now);
      expect(
        await reopened.loadCachedGalleryItems(allowExpired: true),
        isEmpty,
      );
      expect(await reopened.cachedGalleryItemCount(), 0);
    },
  );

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
      'inspiration.cachedGalleryItems.v5':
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

  test('does not replace a usable cache with an empty remote result', () async {
    final source = InspirationGalleryLocalDataSource(now: () => now);
    await source.saveCachedGalleryItems(<InspirationGalleryItemModel>[_item]);

    await source.saveCachedGalleryItems(const <InspirationGalleryItemModel>[]);

    expect(
      await source.loadCachedGalleryItems(allowExpired: true),
      hasLength(1),
    );
  });

  test('keeps Fabricator and Designer carousel pages separate', () async {
    final source = InspirationGalleryLocalDataSource(now: () => now);
    await source.saveCachedCarouselPage(
      InspirationFeedSurface.fabricator,
      items: const <InspirationGalleryItemModel>[_item],
      totalCount: 12,
      nextCursor: 'fabricator-next',
      hasMore: true,
    );

    final fabricator = await source.loadCachedCarouselPage(
      InspirationFeedSurface.fabricator,
    );
    final designer = await source.loadCachedCarouselPage(
      InspirationFeedSurface.designer,
    );

    expect(fabricator?.items.single.id, 'gallery-1');
    expect(fabricator?.nextCursor, 'fabricator-next');
    expect(fabricator?.savedAt, now);
    expect(designer, isNull);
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
  imageUrl:
      'https://firebasestorage.googleapis.com/v0/b/get-estimates-pk.firebasestorage.app/o/carousel_thumbnails%2Fv1%2Faaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.webp?alt=media',
  fallbackImageUrl: '',
  galleryImageUrls: <String>['https://example.com/window.jpg'],
  productId: 'product-1',
);
