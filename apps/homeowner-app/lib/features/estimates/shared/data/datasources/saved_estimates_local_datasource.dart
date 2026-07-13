import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/features/estimates/shared/data/local_models/homeowner_estimate_draft_local_model.dart';
import 'package:app/features/estimates/shared/data/local_models/homeowner_saved_estimate_local_model.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:drift/drift.dart';

class SavedEstimatesLocalDatasource {
  SavedEstimatesLocalDatasource(this._database);

  final AppDatabase _database;

  Stream<List<HomeownerSavedEstimateLocalModel>> watchSavedEstimates(
    HomeownerOwnerScope scope,
  ) {
    final query = _database.select(_database.homeownerSavedEstimateRecords)
      ..where(
        (row) =>
            row.ownerScopeType.equals(scope.scopeTypeValue) &
            row.ownerScopeId.equals(scope.id) &
            row.deletedAt.isNull(),
      )
      ..orderBy([(row) => OrderingTerm.desc(row.updatedAt)]);
    return query.watch().map(
      (rows) => rows
          .map(HomeownerSavedEstimateLocalModel.fromRecord)
          .toList(growable: false),
    );
  }

  Future<List<HomeownerSavedEstimateLocalModel>> listSavedEstimates(
    HomeownerOwnerScope scope,
  ) async {
    final rows =
        await (_database.select(_database.homeownerSavedEstimateRecords)
              ..where(
                (row) =>
                    row.ownerScopeType.equals(scope.scopeTypeValue) &
                    row.ownerScopeId.equals(scope.id) &
                    row.deletedAt.isNull(),
              )
              ..orderBy([(row) => OrderingTerm.desc(row.updatedAt)]))
            .get();
    return rows
        .map(HomeownerSavedEstimateLocalModel.fromRecord)
        .toList(growable: false);
  }

  Future<HomeownerSavedEstimateLocalModel?> findSavedEstimate({
    required HomeownerOwnerScope scope,
    required String localId,
  }) async {
    final row =
        await (_database.select(_database.homeownerSavedEstimateRecords)..where(
              (tbl) =>
                  tbl.localId.equals(localId) &
                  tbl.ownerScopeType.equals(scope.scopeTypeValue) &
                  tbl.ownerScopeId.equals(scope.id),
            ))
            .getSingleOrNull();
    return row == null
        ? null
        : HomeownerSavedEstimateLocalModel.fromRecord(row);
  }

  Future<void> upsertSavedEstimate(HomeownerSavedEstimateLocalModel model) {
    return _database
        .into(_database.homeownerSavedEstimateRecords)
        .insertOnConflictUpdate(
          HomeownerSavedEstimateRecordsCompanion.insert(
            localId: model.localId,
            ownerScopeType: model.ownerScope.scopeTypeValue,
            ownerScopeId: model.ownerScope.id,
            title: model.title,
            detailPayloadJson: model.detailPayloadJson,
            syncStatus: model.syncStatus.name,
            createdAt: model.createdAt,
            updatedAt: model.updatedAt,
            remoteId: Value(model.remoteId),
            folderIconId: Value(model.folderIconId),
            flowLabel: Value(model.flowLabel),
            syncedAt: Value(model.syncedAt),
            deletedAt: Value(model.deletedAt),
          ),
        );
  }

  Future<void> deleteSavedEstimate({
    required HomeownerOwnerScope scope,
    required String localId,
  }) {
    return (_database.delete(_database.homeownerSavedEstimateRecords)..where(
          (row) =>
              row.localId.equals(localId) &
              row.ownerScopeType.equals(scope.scopeTypeValue) &
              row.ownerScopeId.equals(scope.id),
        ))
        .go();
  }

  Future<void> deleteSyncedRowsMissingFromRemote({
    required HomeownerOwnerScope scope,
    required Set<String> remoteIds,
  }) {
    final query = _database.delete(_database.homeownerSavedEstimateRecords)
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

  Stream<List<HomeownerEstimateDraftLocalModel>> watchEstimateDrafts(
    HomeownerOwnerScope scope, {
    String? flowType,
  }) {
    final query = _database.select(_database.homeownerEstimateDraftRecords)
      ..where(
        (row) =>
            row.ownerScopeType.equals(scope.scopeTypeValue) &
            row.ownerScopeId.equals(scope.id),
      )
      ..orderBy([(row) => OrderingTerm.desc(row.updatedAt)]);
    if (flowType != null) {
      query.where((row) => row.flowType.equals(flowType));
    }
    return query.watch().map(
      (rows) => rows
          .map(HomeownerEstimateDraftLocalModel.fromRecord)
          .toList(growable: false),
    );
  }

  Future<HomeownerEstimateDraftLocalModel?> findEstimateDraft({
    required HomeownerOwnerScope scope,
    required String draftId,
  }) async {
    final row =
        await (_database.select(_database.homeownerEstimateDraftRecords)..where(
              (tbl) =>
                  tbl.draftId.equals(draftId) &
                  tbl.ownerScopeType.equals(scope.scopeTypeValue) &
                  tbl.ownerScopeId.equals(scope.id),
            ))
            .getSingleOrNull();
    return row == null
        ? null
        : HomeownerEstimateDraftLocalModel.fromRecord(row);
  }

  Future<void> upsertEstimateDraft(HomeownerEstimateDraftLocalModel model) {
    return _database
        .into(_database.homeownerEstimateDraftRecords)
        .insertOnConflictUpdate(
          HomeownerEstimateDraftRecordsCompanion.insert(
            draftId: model.draftId,
            ownerScopeType: model.ownerScope.scopeTypeValue,
            ownerScopeId: model.ownerScope.id,
            flowType: model.flowType,
            draftKey: model.draftKey,
            payloadJson: model.payloadJson,
            createdAt: model.createdAt,
            updatedAt: model.updatedAt,
            linkedEstimateLocalId: Value(model.linkedEstimateLocalId),
          ),
        );
  }

  Future<void> deleteEstimateDraft({
    required HomeownerOwnerScope scope,
    required String draftId,
  }) {
    return (_database.delete(_database.homeownerEstimateDraftRecords)..where(
          (row) =>
              row.draftId.equals(draftId) &
              row.ownerScopeType.equals(scope.scopeTypeValue) &
              row.ownerScopeId.equals(scope.id),
        ))
        .go();
  }
}
