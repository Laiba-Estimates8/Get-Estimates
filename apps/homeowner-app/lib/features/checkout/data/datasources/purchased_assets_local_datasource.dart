import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/features/checkout/data/local_models/homeowner_purchased_asset_local_model.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:drift/drift.dart';

class PurchasedAssetsLocalDatasource {
  PurchasedAssetsLocalDatasource(this._database);

  final AppDatabase _database;

  Stream<List<HomeownerPurchasedAssetLocalModel>> watchPurchasedAssets(
    HomeownerOwnerScope scope,
  ) {
    final query = _database.select(_database.homeownerPurchasedAssetRecords)
      ..where(
        (row) =>
            row.ownerScopeType.equals(scope.scopeTypeValue) &
            row.ownerScopeId.equals(scope.id) &
            row.deletedAt.isNull(),
      )
      ..orderBy([(row) => OrderingTerm.desc(row.updatedAt)]);
    return query.watch().map(
      (rows) => rows
          .map(HomeownerPurchasedAssetLocalModel.fromRecord)
          .toList(growable: false),
    );
  }

  Future<List<HomeownerPurchasedAssetLocalModel>> listPurchasedAssets(
    HomeownerOwnerScope scope,
  ) async {
    final rows =
        await (_database.select(_database.homeownerPurchasedAssetRecords)
              ..where(
                (row) =>
                    row.ownerScopeType.equals(scope.scopeTypeValue) &
                    row.ownerScopeId.equals(scope.id) &
                    row.deletedAt.isNull(),
              )
              ..orderBy([(row) => OrderingTerm.desc(row.updatedAt)]))
            .get();
    return rows
        .map(HomeownerPurchasedAssetLocalModel.fromRecord)
        .toList(growable: false);
  }

  Future<HomeownerPurchasedAssetLocalModel?> findPurchasedAsset({
    required HomeownerOwnerScope scope,
    required String productId,
  }) async {
    final row =
        await (_database.select(_database.homeownerPurchasedAssetRecords)
              ..where(
                (tbl) =>
                    tbl.productId.equals(productId) &
                    tbl.ownerScopeType.equals(scope.scopeTypeValue) &
                    tbl.ownerScopeId.equals(scope.id),
              ))
            .getSingleOrNull();
    return row == null
        ? null
        : HomeownerPurchasedAssetLocalModel.fromRecord(row);
  }

  Future<void> upsertPurchasedAsset(HomeownerPurchasedAssetLocalModel model) {
    return _database
        .into(_database.homeownerPurchasedAssetRecords)
        .insertOnConflictUpdate(
          HomeownerPurchasedAssetRecordsCompanion.insert(
            productId: model.productId,
            ownerScopeType: model.ownerScope.scopeTypeValue,
            ownerScopeId: model.ownerScope.id,
            title: model.title,
            subtitle: model.subtitle,
            previewImageUrl: model.previewImageUrl,
            syncStatus: model.syncStatus.name,
            createdAt: model.createdAt,
            updatedAt: model.updatedAt,
            remoteId: Value(model.remoteId),
            purchasedAt: Value(model.purchasedAt),
            unitPricePkr: Value(model.unitPricePkr),
            categoryId: Value(model.categoryId),
            paidArchitectureTermsCsv: Value(model.paidArchitectureTermsCsv),
            architectureFullPricePkr: Value(model.architectureFullPricePkr),
            syncedAt: Value(model.syncedAt),
            deletedAt: Value(model.deletedAt),
          ),
        );
  }

  Future<void> deleteSyncedRowsMissingFromRemote({
    required HomeownerOwnerScope scope,
    required Set<String> remoteIds,
  }) {
    final query = _database.delete(_database.homeownerPurchasedAssetRecords)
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
