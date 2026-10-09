import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/features/inspiration_gallery/data/local_models/homeowner_inspiration_gallery_local_model.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

List<HomeownerInspirationGalleryLocalModel> _decodeGalleryRecords(
  List<HomeownerInspirationGalleryRecord> rows,
) => rows
    .map(HomeownerInspirationGalleryLocalModel.fromRecord)
    .toList(growable: false);

class InspirationGalleryLocalDatasource {
  InspirationGalleryLocalDatasource(this._database);

  final AppDatabase _database;

  Stream<List<HomeownerInspirationGalleryLocalModel>> watchAllItems() {
    final query = _database.select(_database.homeownerInspirationGalleryRecords)
      ..orderBy([
        (row) => OrderingTerm.desc(row.sourceUpdatedAt),
        (row) => OrderingTerm.desc(row.cachedAt),
      ]);
    return query.watch().asyncMap(
      (rows) => compute(_decodeGalleryRecords, rows),
    );
  }

  Future<List<HomeownerInspirationGalleryLocalModel>> listAllItems() async {
    final rows =
        await (_database.select(_database.homeownerInspirationGalleryRecords)
              ..orderBy([
                (row) => OrderingTerm.desc(row.sourceUpdatedAt),
                (row) => OrderingTerm.desc(row.cachedAt),
              ]))
            .get();
    return compute(_decodeGalleryRecords, rows);
  }

  Future<int> itemCount() async {
    final table = _database.homeownerInspirationGalleryRecords;
    final count = table.localId.count();
    final row = await (_database.selectOnly(
      table,
    )..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  Future<HomeownerInspirationGalleryLocalModel?> findByLocalId(
    String localId,
  ) async {
    final row = await (_database.select(
      _database.homeownerInspirationGalleryRecords,
    )..where((tbl) => tbl.localId.equals(localId))).getSingleOrNull();
    return row == null
        ? null
        : HomeownerInspirationGalleryLocalModel.fromRecord(row);
  }

  Future<HomeownerInspirationGalleryLocalModel?> findByProductId(
    String productId,
  ) async {
    final normalized = productId.trim();
    if (normalized.isEmpty) return null;
    final rows =
        await (_database.select(_database.homeownerInspirationGalleryRecords)
              ..where((tbl) => tbl.productId.equals(normalized))
              ..orderBy([
                (tbl) => OrderingTerm.desc(tbl.sourceUpdatedAt),
                (tbl) => OrderingTerm.desc(tbl.cachedAt),
              ]))
            .get();
    if (rows.isEmpty) {
      return null;
    }
    rows.sort((a, b) {
      if (a.sourceCollection == b.sourceCollection) {
        return 0;
      }
      return a.sourceCollection == 'products' ? -1 : 1;
    });
    return HomeownerInspirationGalleryLocalModel.fromRecord(rows.first);
  }

  Future<DateTime?> latestCachedAt() async {
    final row =
        await (_database.select(_database.homeownerInspirationGalleryRecords)
              ..orderBy([(tbl) => OrderingTerm.desc(tbl.cachedAt)])
              ..limit(1))
            .getSingleOrNull();
    return row?.cachedAt;
  }

  Future<void> replaceAll(
    List<HomeownerInspirationGalleryLocalModel> models,
  ) async {
    final ids = models.map((model) => model.localId).toSet();
    await _database.transaction(() async {
      if (ids.isEmpty) {
        await _database
            .delete(_database.homeownerInspirationGalleryRecords)
            .go();
      } else {
        await (_database.delete(
          _database.homeownerInspirationGalleryRecords,
        )..where((row) => row.localId.isNotIn(ids.toList()))).go();
      }

      await upsertAll(models);
    });
  }

  /// Keep the existing catalog visible, but never mark partial sync as complete.
  Future<void> markRefreshIncomplete() async {
    await _database
        .update(_database.homeownerInspirationGalleryRecords)
        .write(
          HomeownerInspirationGalleryRecordsCompanion(
            cachedAt: Value(DateTime.fromMillisecondsSinceEpoch(0)),
          ),
        );
  }

  /// Insert a fetched page without deleting designs from other pages/categories.
  Future<void> upsertAll(
    List<HomeownerInspirationGalleryLocalModel> models,
  ) async {
    await _database.batch((batch) {
      batch.insertAllOnConflictUpdate(
        _database.homeownerInspirationGalleryRecords,
        models
            .map(
              (model) => HomeownerInspirationGalleryRecordsCompanion.insert(
                localId: model.localId,
                sourceCollection: model.sourceCollection,
                sourceDocumentId: model.sourceDocumentId,
                title: model.title,
                tag: model.tag,
                allTagsJson: model.allTagsJson,
                displayTagsJson: model.displayTagsJson,
                description: model.description,
                category: model.category,
                categoryId: model.categoryId,
                subCategory: model.subCategory,
                subCategoryId: model.subCategoryId,
                galleryImageUrlsJson: model.galleryImageUrlsJson,
                architectureImageKindsJson: model.architectureImageKindsJson,
                architectureLayoutLockedJson:
                    model.architectureLayoutLockedJson,
                aspectRatio: model.aspectRatio,
                isArchitecture: Value(model.isArchitecture),
                sourcePayloadJson: model.sourcePayloadJson,
                cachedAt: model.cachedAt,
                heroImageUrl: Value(model.heroImageUrl),
                fallbackImageUrl: Value(model.fallbackImageUrl),
                productId: Value(model.productId),
                sourceUpdatedAt: Value(model.sourceUpdatedAt),
              ),
            )
            .toList(growable: false),
      );
    });
  }
}
