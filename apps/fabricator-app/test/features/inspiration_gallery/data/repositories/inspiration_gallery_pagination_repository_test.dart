import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_datasource.dart';
import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_repository_impl.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_feed_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockRemote extends Mock implements InspirationGalleryRemoteDataSource {}

class _MockLocal extends Mock implements InspirationGalleryLocalDataSource {
  _MockLocal() {
    when(() => excludeWithdrawn(any())).thenAnswer(
      (invocation) async =>
          invocation.positionalArguments.first
              as List<InspirationGalleryItemModel>,
    );
  }
}

void main() {
  test('stale cache refresh is returned to the current screen', () async {
    final remote = _MockRemote();
    final local = _MockLocal();
    final repository = InspirationGalleryRepositoryImpl(remote, local);
    when(
      () => local.loadCachedCarouselPage(InspirationFeedSurface.fabricator),
    ).thenAnswer(
      (_) async => CachedInspirationCarouselPage(
        items: [_item],
        totalCount: 1,
        nextCursor: 'old',
        hasMore: false,
        savedAt: DateTime.now().subtract(const Duration(minutes: 6)),
      ),
    );
    when(
      () => remote.loadCarouselPage(
        cursor: '',
        pageSize: 10,
        surface: InspirationFeedSurface.fabricator,
      ),
    ).thenAnswer(
      (_) async => const InspirationFeedPageModel(
        items: [_item],
        totalCount: 400,
        nextCursor: 'fresh',
        hasMore: true,
      ),
    );
    when(
      () => local.saveCachedCarouselPage(
        InspirationFeedSurface.fabricator,
        items: any(named: 'items'),
        totalCount: any(named: 'totalCount'),
        nextCursor: any(named: 'nextCursor'),
        hasMore: any(named: 'hasMore'),
      ),
    ).thenAnswer((_) async {});
    final result = await repository.loadCarouselPage();
    result.when(
      success: (page) {
        expect(page.nextCursor, 'fresh');
        expect(page.totalCount, 400);
      },
      failure: (error) => fail(error.message),
    );
  });
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('cold gallery load returns preview before complete refresh', () async {
    final remote = _MockRemote();
    final local = _MockLocal();
    final repository = InspirationGalleryRepositoryImpl(remote, local);
    when(
      () => local.loadCachedGalleryItems(allowExpired: true),
    ).thenAnswer((_) async => const <InspirationGalleryItemModel>[]);
    when(
      () => remote.loadGalleryPreview(),
    ).thenAnswer((_) async => const <InspirationGalleryItemModel>[_item]);
    when(
      () => local.saveCachedGalleryItems(const <InspirationGalleryItemModel>[
        _item,
      ], isComplete: false),
    ).thenAnswer((_) async {});

    final result = await repository.loadGallery();

    result.when(
      success: (items) => expect(items.single.id, 'design-1'),
      failure: (failure) => fail('Unexpected failure: ${failure.message}'),
    );
    verify(() => remote.loadGalleryPreview()).called(1);
    verify(
      () => local.saveCachedGalleryItems(const <InspirationGalleryItemModel>[
        _item,
      ], isComplete: false),
    ).called(1);
    verifyNever(() => remote.loadGallery());
  });

  test('incomplete preview cache is always stale', () async {
    final remote = _MockRemote();
    final local = _MockLocal();
    final repository = InspirationGalleryRepositoryImpl(remote, local);
    when(
      () => local.latestGalleryCachedAt(),
    ).thenAnswer((_) async => DateTime.now());
    when(() => local.cachedGalleryItemCount()).thenAnswer((_) async => 80);
    when(() => local.isGalleryCacheComplete()).thenAnswer((_) async => false);

    expect(await repository.isCacheStale(), isTrue);
  });

  test(
    'cold gallery falls back to complete read when preview is empty',
    () async {
      final remote = _MockRemote();
      final local = _MockLocal();
      final repository = InspirationGalleryRepositoryImpl(remote, local);
      when(
        () => local.loadCachedGalleryItems(allowExpired: true),
      ).thenAnswer((_) async => const <InspirationGalleryItemModel>[]);
      when(
        () => remote.loadGalleryPreview(),
      ).thenAnswer((_) async => const <InspirationGalleryItemModel>[]);
      when(
        () => remote.loadGallery(),
      ).thenAnswer((_) async => const <InspirationGalleryItemModel>[_item]);
      when(
        () => local.saveCachedGalleryItems(const <InspirationGalleryItemModel>[
          _item,
        ], fetchedAt: any(named: 'fetchedAt')),
      ).thenAnswer((_) async {});

      final result = await repository.loadGallery();

      result.when(
        success: (items) => expect(items.single.id, 'design-1'),
        failure: (failure) => fail('Unexpected failure: ${failure.message}'),
      );
      verify(() => remote.loadGallery()).called(1);
    },
  );

  test('carousel failure never loads original gallery images', () async {
    final remote = _MockRemote();
    final local = _MockLocal();
    final repository = InspirationGalleryRepositoryImpl(remote, local);
    when(
      () => local.loadCachedCarouselPage(InspirationFeedSurface.fabricator),
    ).thenAnswer((_) async => null);
    when(
      () => remote.loadCarouselPage(
        cursor: '',
        pageSize: 10,
        surface: InspirationFeedSurface.fabricator,
      ),
    ).thenThrow(StateError('offline'));
    final result = await repository.loadCarouselPage();
    result.when(
      success: (_) => fail('Must not substitute original images'),
      failure: (_) {},
    );
    verifyNever(() => remote.loadGallery());
  });
  test('maps carousel page items, cursor, total and hasMore', () async {
    final remote = _MockRemote();
    final local = _MockLocal();
    final repository = InspirationGalleryRepositoryImpl(remote, local);
    when(
      () => local.loadCachedCarouselPage(InspirationFeedSurface.fabricator),
    ).thenAnswer((_) async => null);
    when(
      () => local.saveCachedCarouselPage(
        InspirationFeedSurface.fabricator,
        items: const <InspirationGalleryItemModel>[_item],
        totalCount: 400,
        nextCursor: 'next-page',
        hasMore: true,
      ),
    ).thenAnswer((_) async {});
    when(
      () => remote.loadCarouselPage(
        cursor: '',
        pageSize: 10,
        surface: InspirationFeedSurface.fabricator,
      ),
    ).thenAnswer(
      (_) async => const InspirationFeedPageModel(
        items: <InspirationGalleryItemModel>[_item],
        totalCount: 400,
        nextCursor: 'next-page',
        hasMore: true,
      ),
    );

    final result = await repository.loadCarouselPage();

    result.when(
      success: (page) {
        expect(page.items.map((item) => item.id), <String>['design-1']);
        expect(page.totalCount, 400);
        expect(page.nextCursor, 'next-page');
        expect(page.hasMore, isTrue);
      },
      failure: (failure) => fail('Unexpected failure: ${failure.message}'),
    );
    verify(
      () => remote.loadCarouselPage(
        cursor: '',
        pageSize: 10,
        surface: InspirationFeedSurface.fabricator,
      ),
    ).called(1);
  });

  test('passes the Designer surface to the backend feed', () async {
    final remote = _MockRemote();
    final local = _MockLocal();
    final repository = InspirationGalleryRepositoryImpl(remote, local);
    when(
      () => local.loadCachedCarouselPage(InspirationFeedSurface.designer),
    ).thenAnswer((_) async => null);
    when(
      () => local.saveCachedCarouselPage(
        InspirationFeedSurface.designer,
        items: const <InspirationGalleryItemModel>[_item],
        totalCount: 1,
        nextCursor: '',
        hasMore: false,
      ),
    ).thenAnswer((_) async {});
    when(
      () => remote.loadCarouselPage(
        cursor: '',
        pageSize: 6,
        surface: InspirationFeedSurface.designer,
      ),
    ).thenAnswer(
      (_) async => const InspirationFeedPageModel(
        items: <InspirationGalleryItemModel>[_item],
        totalCount: 1,
        nextCursor: '',
        hasMore: false,
      ),
    );

    final result = await repository.loadCarouselPage(
      pageSize: 6,
      surface: InspirationFeedSurface.designer,
    );

    result.when(
      success: (page) => expect(page.items.single.id, 'design-1'),
      failure: (failure) => fail('Unexpected failure: ${failure.message}'),
    );
    verify(
      () => remote.loadCarouselPage(
        cursor: '',
        pageSize: 6,
        surface: InspirationFeedSurface.designer,
      ),
    ).called(1);
  });

  test('serves a role-scoped first page without waiting for remote', () async {
    final remote = _MockRemote();
    final local = _MockLocal();
    final repository = InspirationGalleryRepositoryImpl(remote, local);
    when(
      () => local.loadCachedCarouselPage(InspirationFeedSurface.designer),
    ).thenAnswer(
      (_) async => CachedInspirationCarouselPage(
        items: const <InspirationGalleryItemModel>[_item],
        totalCount: 1,
        nextCursor: '',
        hasMore: false,
        savedAt: DateTime.now(),
      ),
    );

    final result = await repository.loadCarouselPage(
      pageSize: 6,
      surface: InspirationFeedSurface.designer,
    );

    result.when(
      success: (page) => expect(page.items.single.id, 'design-1'),
      failure: (failure) => fail('Unexpected failure: ${failure.message}'),
    );
    verifyNever(
      () => remote.loadCarouselPage(
        cursor: '',
        pageSize: 6,
        surface: InspirationFeedSurface.designer,
      ),
    );
  });
}

const _item = InspirationGalleryItemModel(
  id: 'design-1',
  title: 'Design 1',
  tag: 'Modern',
  allTags: <String>['Modern'],
  displayTags: <String>['Modern'],
  description: '',
  descriptionHtml: '',
  category: 'Windows',
  categoryId: 'windows',
  subCategory: 'Sliding',
  subCategoryId: 'sliding_window',
  imageUrl: 'https://example.com/thumb.jpg',
  fallbackImageUrl: 'https://example.com/original.jpg',
  galleryImageUrls: <String>[],
  productId: 'product-1',
);
