import 'package:app/core/persistence/homeowner_owner_scope_resolver.dart';
import 'package:app/core/sync/models/sync_task.dart';
import 'package:app/core/sync/sync_handler.dart';
import 'package:app/features/inspiration_gallery/data/datasources/saved_designs_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/services/design_wishlist_cloud_service.dart';
import 'package:app/features/inspiration_gallery/data/stores/design_wishlist_store.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';

class SavedDesignSyncHandler implements SyncHandler {
  SavedDesignSyncHandler({
    required this._localDatasource,
    required this._ownerScopeResolver,
    required this._cloudService,
  });

  final SavedDesignsLocalDatasource _localDatasource;
  final HomeownerOwnerScopeResolver _ownerScopeResolver;
  final DesignWishlistCloudService _cloudService;

  @override
  String get entityType => DesignWishlist.savedDesignEntityType;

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
      final rows = await _localDatasource.listSavedDesigns(task.ownerScope);
      final payload = rows
          .map(
            (row) => DesignWishlist.encodeEntry(
              row.designId,
              SavedDesignMeta(
                title: row.title,
                previewImageUrl: row.previewImageUrl,
                productId: row.productId,
              ),
            ),
          )
          .toList(growable: false);
      await _cloudService.saveSavedDesignStrings(task.ownerScope.id, payload);

      final target = await _localDatasource.findSavedDesign(
        scope: task.ownerScope,
        designId: task.entityLocalId,
      );
      final now = DateTime.now();
      if (target == null) {
        return const SyncTaskExecutionResult.success();
      }
      if (target.isDeleted) {
        await _localDatasource.deleteSavedDesign(
          scope: task.ownerScope,
          designId: task.entityLocalId,
        );
      } else {
        await _localDatasource.upsertSavedDesign(
          target.copyWith(
            remoteId: target.remoteId ?? target.designId,
            syncStatus: EntitySyncStatus.synced,
            syncedAt: now,
            deletedAt: null,
          ),
        );
      }
      return const SyncTaskExecutionResult.success();
    } catch (error) {
      return SyncTaskExecutionResult.retry(
        errorCode: 'sync_exception',
        errorMessage: '$error',
      );
    }
  }
}
