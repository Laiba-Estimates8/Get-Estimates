import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/features/inspiration_gallery/data/local_models/homeowner_saved_design_local_model.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:drift/drift.dart';

class SavedDesignsLocalDatasource {
  SavedDesignsLocalDatasource(this._database);

  final AppDatabase _database;

  Stream<List<HomeownerSavedDesignLocalModel>> watchSavedDesigns(
    HomeownerOwnerScope scope,
  ) {
    final query = _database.select(_database.homeownerSavedDesignRecords)
      ..where(
        (row) =>
            row.ownerScopeType.equals(scope.scopeTypeValue) &
            row.ownerScopeId.equals(scope.id) &
            row.deletedAt.isNull(),
      )
      ..orderBy([(row) => OrderingTerm.desc(row.updatedAt)]);
    return query.watch().map(
      (rows) => rows
          .map(HomeownerSavedDesignLocalModel.fromRecord)
          .toList(growable: false),
    );
  }

  Future<List<HomeownerSavedDesignLocalModel>> listSavedDesigns(
    HomeownerOwnerScope scope, {
    bool includeDeleted = false,
  }) async {
    final query = _database.select(_database.homeownerSavedDesignRecords)
      ..where(
        (row) =>
            row.ownerScopeType.equals(scope.scopeTypeValue) &
            row.ownerScopeId.equals(scope.id),
      )
      ..orderBy([(row) => OrderingTerm.desc(row.updatedAt)]);
    if (!includeDeleted) {
      query.where((row) => row.deletedAt.isNull());
    }
    final rows = await query.get();
    return rows
        .map(HomeownerSavedDesignLocalModel.fromRecord)
        .toList(growable: false);
  }

  Future<HomeownerSavedDesignLocalModel?> findSavedDesign({
    required HomeownerOwnerScope scope,
    required String designId,
  }) async {
    final row =
        await (_database.select(_database.homeownerSavedDesignRecords)..where(
              (tbl) =>
                  tbl.designId.equals(designId) &
                  tbl.ownerScopeType.equals(scope.scopeTypeValue) &
                  tbl.ownerScopeId.equals(scope.id),
            ))
            .getSingleOrNull();
    return row == null ? null : HomeownerSavedDesignLocalModel.fromRecord(row);
  }

  Future<void> upsertSavedDesign(HomeownerSavedDesignLocalModel model) {
    return _database
        .into(_database.homeownerSavedDesignRecords)
        .insertOnConflictUpdate(
          HomeownerSavedDesignRecordsCompanion.insert(
            designId: model.designId,
            ownerScopeType: model.ownerScope.scopeTypeValue,
            ownerScopeId: model.ownerScope.id,
            title: model.title,
            previewImageUrl: model.previewImageUrl,
            syncStatus: model.syncStatus.name,
            createdAt: model.createdAt,
            updatedAt: model.updatedAt,
            remoteId: Value(model.remoteId),
            productId: Value(model.productId),
            syncedAt: Value(model.syncedAt),
            deletedAt: Value(model.deletedAt),
          ),
        );
  }

  Future<void> deleteSavedDesign({
    required HomeownerOwnerScope scope,
    required String designId,
  }) {
    return (_database.delete(_database.homeownerSavedDesignRecords)..where(
          (row) =>
              row.designId.equals(designId) &
              row.ownerScopeType.equals(scope.scopeTypeValue) &
              row.ownerScopeId.equals(scope.id),
        ))
        .go();
  }

  Future<void> deleteSyncedRowsMissingFromRemote({
    required HomeownerOwnerScope scope,
    required Set<String> remoteIds,
  }) {
    final query = _database.delete(_database.homeownerSavedDesignRecords)
      ..where(
        (row) =>
            row.ownerScopeType.equals(scope.scopeTypeValue) &
            row.ownerScopeId.equals(scope.id) &
            row.syncStatus.equals(EntitySyncStatus.synced.name) &
            row.deletedAt.isNull() &
            row.remoteId.isNotNull(),
      );
    if (remoteIds.isNotEmpty) {
      query.where((row) => row.remoteId.isNotIn(remoteIds.toList()));
    }
    return query.go();
  }
}
