import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/local_models/homeowner_inspiration_gallery_local_model.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_catalog_repository_impl.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InspirationGalleryCatalogRepositoryImpl', () {
    late AppDatabase database;
    late InspirationGalleryLocalDatasource localDatasource;
    late InspirationGalleryCatalogRepositoryImpl repository;

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      await database.ensureReady();
      localDatasource = InspirationGalleryLocalDatasource(database);
      repository = InspirationGalleryCatalogRepositoryImpl(
        localDatasource: localDatasource,
        minimumCompleteCatalogSize: 1,
      );
    });

    tearDown(() async {
      await database.close();
    });

    test('keeps a fresh cached Windows catalog unchanged on refresh', () async {
      final businessDatabase = AppDatabase.forTesting(NativeDatabase.memory());
      await businessDatabase.ensureReady();
      addTearDown(businessDatabase.close);
      final now = DateTime.now();
      await businessDatabase
          .into(businessDatabase.homeownerEstimateDraftRecords)
          .insert(
            HomeownerEstimateDraftRecordsCompanion.insert(
              draftId: 'preserved-draft',
              ownerScopeType: 'user',
              ownerScopeId: 'owner',
              flowType: 'windows',
              draftKey: 'window-draft',
              payloadJson: '{"width":10}',
              createdAt: now,
              updatedAt: now,
            ),
          );
      // An unreadable legacy gallery table must not be consulted by the new cache.
      await businessDatabase.customStatement(
        'DROP TABLE homeowner_inspiration_gallery_records',
      );
      await expectLater(
        InspirationGalleryLocalDatasource(businessDatabase).listAllItems(),
        throwsA(isA<Exception>()),
      );
      await localDatasource.replaceAll([
        HomeownerInspirationGalleryLocalModel(
          localId: 'window-1',
          sourceCollection: 'inspiration_gallery',
          sourceDocumentId: 'window-1',
          title: 'Three Lite Sliding Window',
          tag: 'Sliding Window',
          allTags: const ['Windows', 'Sliding Window'],
          displayTags: const ['Sliding Window'],
          description: 'Aluminum sliding window',
          category: 'Windows',
          categoryId: 'windows',
          subCategory: 'Sliding Window',
          subCategoryId: 'sliding_window',
          heroImageUrl: 'https://example.com/window.jpg',
          productId: 'product-window-1',
          aspectRatio: 1,
          isArchitecture: false,
          cachedAt: DateTime.now(),
          sourcePayload: const {},
        ),
      ]);

      await repository.refreshGalleryItems();

      final cached = await repository.getCachedGalleryItems();
      expect(cached, hasLength(1));
      expect(cached.single.localId, 'window-1');
      expect(cached.single.categoryId, 'windows');
      expect(await localDatasource.itemCount(), 1);
      final streamed = await repository.watchGalleryItems().first;
      expect(streamed.single.localId, 'window-1');
      expect(streamed.single.allTags, ['Windows', 'Sliding Window']);
      expect(await repository.isCacheStale(), isFalse);
      await localDatasource.replaceAll([]);
      final drafts = await businessDatabase
          .select(businessDatabase.homeownerEstimateDraftRecords)
          .get();
      expect(drafts.single.payloadJson, '{"width":10}');
    });
  });
}
