import 'package:app/core/persistence/homeowner_owner_scope_resolver.dart';
import 'package:app/core/sync/models/sync_task.dart';
import 'package:app/core/sync/sync_handler.dart';
import 'package:app/features/checkout/data/datasources/purchased_assets_local_datasource.dart';
import 'package:app/features/checkout/data/services/purchased_assets_cloud_service.dart';
import 'package:app/features/checkout/data/stores/user_purchased_assets_store.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';

class PurchasedAssetSyncHandler implements SyncHandler {
  PurchasedAssetSyncHandler({
    required this._localDatasource,
    required this._ownerScopeResolver,
    required this._cloudService,
  });

  final PurchasedAssetsLocalDatasource _localDatasource;
  final HomeownerOwnerScopeResolver _ownerScopeResolver;
  final PurchasedAssetsCloudService _cloudService;

  @override
  String get entityType => PurchasedAssetsStore.purchasedAssetEntityType;

  @override
  Future<SyncTaskExecutionResult> handle(SyncTask task) async {
    if (task.ownerScope.type != HomeownerOwnerScopeType.user) {
      return const SyncTaskExecutionResult.cancelled(
        errorCode: 'guest_scope_not_syncable',
      );
    }

    final activeScope = await _ownerScopeResolver.resolveCurrentScope();
    if (!activeScope.isUser || activeScope.id != task.ownerScope.id) {
      return const SyncTaskExecutionResult.retry(
        errorCode: 'auth_scope_unavailable',
        errorMessage: 'Signed-in owner scope is not active.',
      );
    }

    try {
      final rows = await _localDatasource.listPurchasedAssets(task.ownerScope);
      final payload = rows
          .map(PurchasedAssetsStore.encodeLocalModel)
          .toList(growable: false);
      await _cloudService.savePurchasedAssetStrings(task.ownerScope.id, payload);

      final target = await _localDatasource.findPurchasedAsset(
        scope: task.ownerScope,
        productId: task.entityLocalId,
      );
      if (target == null) {
        return const SyncTaskExecutionResult.success();
      }
      await _localDatasource.upsertPurchasedAsset(
        target.copyWith(
          remoteId: target.remoteId ?? target.productId,
          syncStatus: EntitySyncStatus.synced,
          syncedAt: DateTime.now(),
          deletedAt: null,
        ),
      );
      return const SyncTaskExecutionResult.success();
    } catch (error) {
      return SyncTaskExecutionResult.retry(
        errorCode: 'sync_exception',
        errorMessage: '$error',
      );
    }
  }
}
