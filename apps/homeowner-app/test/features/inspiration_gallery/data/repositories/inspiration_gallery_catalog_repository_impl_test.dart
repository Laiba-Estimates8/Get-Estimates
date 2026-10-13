import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/local_models/homeowner_inspiration_gallery_local_model.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_catalog_repository_impl.dart';
import 'package:app/features/inspiration_gallery/domain/support/homeowner_category_tag_contract.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InspirationGalleryCatalogRepositoryImpl', () {
    late AppDatabase database;
    late InspirationGalleryLocalDatasource localDatasource;
    late InspirationGalleryCatalogRepositoryImpl repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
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

    test(
      'publishes pages before completion and grows six Safety Grills to 179',
      () async {
        await localDatasource.replaceAll([
          cachedDesign('old-window', 'windows'),
        ]);
        final docs = List.generate(
          179,
          (index) => GalleryDocument('grill-$index'),
        );
        repository = InspirationGalleryCatalogRepositoryImpl(
          localDatasource: localDatasource,
          minimumCompleteCatalogSize: 1,
          loadSources:
              ({
                bool forceRefresh = false,
                bool includeProducts = true,
                onBatch,
              }) async {
                await onBatch!((
                  galleryDocs: docs.take(6).toList(),
                  productDocs: <GalleryDocument>[],
                ));
                var cached = await repository.getCachedGalleryItems();
                expect(
                  cached.where(
                    (row) => row.sourceDocumentId.startsWith('grill-'),
                  ),
                  hasLength(6),
                );
                expect(
                  cached.any((row) => row.localId == 'old-window'),
                  isTrue,
                );
                expect(await repository.isCacheStale(), isTrue);
                await onBatch((
                  galleryDocs: docs.skip(6).toList(),
                  productDocs: <GalleryDocument>[],
                ));
                cached = await repository.getCachedGalleryItems();
                expect(
                  cached.where(
                    (row) => row.sourceDocumentId.startsWith('grill-'),
                  ),
                  hasLength(179),
                );
                expect(
                  cached.any((row) => row.localId == 'old-window'),
                  isTrue,
                );
                return (galleryDocs: docs, productDocs: <GalleryDocument>[]);
              },
        );
        await repository.refreshGalleryItems(forceRefresh: true);
        final completed = await repository.getCachedGalleryItems();
        expect(completed, hasLength(179));
        expect(completed.any((row) => row.localId == 'old-window'), isFalse);
        expect(await repository.isCacheStale(), isFalse);
      },
    );

    test(
      'failed completion keeps downloaded pages and remains retryable',
      () async {
        await localDatasource.replaceAll([
          cachedDesign('existing-door', 'room_door'),
        ]);
        var fail = true;
        var calls = 0;
        repository = InspirationGalleryCatalogRepositoryImpl(
          localDatasource: localDatasource,
          minimumCompleteCatalogSize: 1,
          loadSources:
              ({
                bool forceRefresh = false,
                bool includeProducts = true,
                onBatch,
              }) async {
                calls++;
                final docs = [GalleryDocument('new-grill')];
                await onBatch!((
                  galleryDocs: docs,
                  productDocs: <GalleryDocument>[],
                ));
                if (fail) throw StateError('later page failed');
                return (galleryDocs: docs, productDocs: <GalleryDocument>[]);
              },
        );
        await expectLater(
          repository.refreshGalleryItems(forceRefresh: true),
          throwsStateError,
        );
        expect(
          (await repository.getCachedGalleryItems()).map((row) => row.localId),
          unorderedEquals(['existing-door', 'new-grill']),
        );
        expect(await repository.isCacheStale(), isTrue);
        fail = false;
        await repository.refreshGalleryItems();
        expect(calls, 2);
        expect(await repository.getCachedGalleryItems(), hasLength(1));
        expect(await repository.isCacheStale(), isFalse);
      },
    );

    test(
      'retains all categories across incremental gallery and product pages',
      () async {
        const categories = [
          'architecture',
          'space_designer',
          'ceilings',
          'railings',
          'entrance_door',
          'room_door',
          'windows',
          'main_gate',
          'clothing_wardrobe',
          'safety_grills',
          'kitchen_cabinets',
          'wardrobe_panels',
        ];
        await localDatasource.replaceAll([
          cachedDesign('old-window', 'windows'),
        ]);
        final gallery = <GalleryDocument>[];
        final products = <GalleryDocument>[];
        repository = InspirationGalleryCatalogRepositoryImpl(
          localDatasource: localDatasource,
          minimumCompleteCatalogSize: 1,
          loadSources:
              ({
                bool forceRefresh = false,
                bool includeProducts = true,
                onBatch,
              }) async {
                for (final category in categories) {
                  final product = GalleryDocument(
                    'product-$category',
                    categoryId: category,
                  );
                  final design = GalleryDocument(
                    'design-$category',
                    productId: product.id,
                    categoryId: category,
                  );
                  products.add(product);
                  gallery.add(design);
                  await onBatch!((
                    galleryDocs: <GalleryDocument>[],
                    productDocs: [product],
                  ));
                  await onBatch((
                    galleryDocs: [design],
                    productDocs: <GalleryDocument>[],
                  ));
                  final cached = await repository.getCachedGalleryItems();
                  // Later pages must not erase categories already downloaded.
                  expect(
                    cached.map((row) => row.sourceDocumentId),
                    containsAll(gallery.map((row) => row.id)),
                  );
                  final mapped = cached.singleWhere(
                    (row) => row.localId == design.id,
                  );
                  final route = switch (category) {
                    'kitchen_cabinets' => 'kitchen_wardrobe',
                    'wardrobe_panels' => 'aluminum_panel',
                    _ => category,
                  };
                  expect(
                    HomeownerCategoryTagContract.matchesPromotedCategory(
                      promotedCategoryId: route,
                      categoryId: mapped.categoryId,
                      subCategoryId: mapped.subCategoryId,
                      tags: mapped.allTags,
                    ),
                    isTrue,
                    reason: '$category must remain browsable after mapping',
                  );
                  expect(
                    cached.where((row) => row.productId == product.id),
                    hasLength(1),
                  );
                  expect(await repository.isCacheStale(), isTrue);
                }
                return (galleryDocs: gallery, productDocs: products);
              },
        );
        await repository.refreshGalleryItems(forceRefresh: true);
        final complete = await repository.getCachedGalleryItems();
        expect(complete, hasLength(categories.length));
        expect(
          complete.map((row) => row.sourceDocumentId),
          unorderedEquals(gallery.map((row) => row.id)),
        );
        expect(complete.where((row) => row.isArchitecture), hasLength(1));
        expect(await repository.isCacheStale(), isFalse);
      },
    );

    test(
      'gallery and product batches remain deduplicated while loading',
      () async {
        await localDatasource.replaceAll([
          cachedDesign('old-window', 'windows'),
        ]);
        repository = InspirationGalleryCatalogRepositoryImpl(
          localDatasource: localDatasource,
          minimumCompleteCatalogSize: 1,
          loadSources:
              ({
                bool forceRefresh = false,
                bool includeProducts = true,
                onBatch,
              }) async {
                final product = GalleryDocument('product-1');
                final gallery = GalleryDocument(
                  'gallery-1',
                  productId: 'product-1',
                );
                await onBatch!((
                  galleryDocs: <GalleryDocument>[],
                  productDocs: [product],
                ));
                await onBatch((
                  galleryDocs: [gallery],
                  productDocs: <GalleryDocument>[],
                ));
                final cached = await repository.getCachedGalleryItems();
                expect(
                  cached.where((row) => row.productId == 'product-1'),
                  hasLength(1),
                );
                return (galleryDocs: [gallery], productDocs: [product]);
              },
        );
        await repository.refreshGalleryItems(forceRefresh: true);
        expect(
          (await repository.getCachedGalleryItems()).single.localId,
          'gallery-1',
        );
      },
    );
  });
}

// Test-only snapshot fake: the repository only consumes id and data().
// ignore: subtype_of_sealed_class
class GalleryDocument extends Fake
    implements QueryDocumentSnapshot<Map<String, dynamic>> {
  GalleryDocument(
    this.id, {
    this.productId = '',
    this.categoryId = 'safety_grills',
  });
  @override
  final String id;
  final String productId;
  final String categoryId;
  @override
  Map<String, dynamic> data() => {
    'title': id,
    'categoryId': categoryId,
    'status': 'active',
    'tags': ['home_category:$categoryId'],
    'productId': productId,
    'imageUrl': 'https://example.com/grill.jpg',
  };
}

HomeownerInspirationGalleryLocalModel cachedDesign(
  String id,
  String category,
) => HomeownerInspirationGalleryLocalModel(
  localId: id,
  sourceCollection: 'inspiration_gallery',
  sourceDocumentId: id,
  title: id,
  tag: '',
  allTags: const [],
  displayTags: const [],
  description: '',
  category: category,
  categoryId: category,
  subCategory: '',
  subCategoryId: '',
  aspectRatio: 1,
  isArchitecture: false,
  cachedAt: DateTime.now(),
  sourcePayload: const {},
);
