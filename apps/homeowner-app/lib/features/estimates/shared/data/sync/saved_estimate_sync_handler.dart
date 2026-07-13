import 'package:app/core/persistence/homeowner_owner_scope_resolver.dart';
import 'package:app/core/sync/sync_handler.dart';
import 'package:app/core/sync/models/sync_task.dart';
import 'package:app/features/estimates/shared/data/datasources/saved_estimates_local_datasource.dart';
import 'package:app/features/estimates/shared/data/services/saved_estimate_cloud_service.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:app/shared/models/sync_operation.dart';

class SavedEstimateSyncHandler implements SyncHandler {
  SavedEstimateSyncHandler({
    required SavedEstimatesLocalDatasource localDatasource,
    required HomeownerOwnerScopeResolver ownerScopeResolver,
    required SavedEstimateCloudService cloudService,
  }) : this._(localDatasource, ownerScopeResolver, cloudService);

  SavedEstimateSyncHandler._(
    this._localDatasource,
    this._ownerScopeResolver,
    this._cloudService,
  );

  final SavedEstimatesLocalDatasource _localDatasource;
  final HomeownerOwnerScopeResolver _ownerScopeResolver;
  final SavedEstimateCloudService _cloudService;

  @override
  String get entityType => 'saved_estimate';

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
      switch (task.operation) {
        case SyncOperation.create:
        case SyncOperation.update:
          final row = await _localDatasource.findSavedEstimate(
            scope: task.ownerScope,
            localId: task.entityLocalId,
          );
          if (row == null) {
            return const SyncTaskExecutionResult.cancelled(
              errorCode: 'missing_local_row',
            );
          }
          final result = await _cloudService.saveEstimate(
            designId: row.localId,
            title: row.title,
            payload: row.detailPayload,
            folderIconId: row.folderIconId,
            screenName: 'SavedEstimateSyncHandler',
          );
          if (result.status == SavedEstimateCloudStatus.failure) {
            return SyncTaskExecutionResult.retry(
              errorCode: 'cloud_write_failed',
              errorMessage: '${result.error}',
            );
          }
          await _localDatasource.upsertSavedEstimate(
            row.copyWith(
              remoteId: '${task.ownerScope.id}_${row.localId}',
              syncStatus: EntitySyncStatus.synced,
              syncedAt: DateTime.now(),
              deletedAt: null,
            ),
          );
          return const SyncTaskExecutionResult.success();
        case SyncOperation.delete:
          await _cloudService.deleteEstimate(
            designId: task.entityLocalId,
            savedEstimateFirestoreDocId: task.remoteId,
            screenName: 'SavedEstimateSyncHandler',
          );
          await _localDatasource.deleteSavedEstimate(
            scope: task.ownerScope,
            localId: task.entityLocalId,
          );
          return const SyncTaskExecutionResult.success();
      }
    } catch (error) {
      return SyncTaskExecutionResult.retry(
        errorCode: 'sync_exception',
        errorMessage: '$error',
      );
    }
  }
}
