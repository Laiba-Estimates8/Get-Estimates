import 'package:app/core/sync/models/sync_task.dart';
import 'package:app/core/sync/sync_handler.dart';
import 'package:app/features/checkout/data/stores/user_purchased_assets_store.dart';

/// Retires legacy client-authored purchase sync jobs. Only Office-reviewed
/// backend orders may create purchase entitlements.
class PurchasedAssetSyncHandler implements SyncHandler {
  const PurchasedAssetSyncHandler();

  @override
  String get entityType => PurchasedAssetsStore.purchasedAssetEntityType;

  @override
  Future<SyncTaskExecutionResult> handle(SyncTask task) async =>
      const SyncTaskExecutionResult.cancelled(errorCode: 'server_owned_entitlement');
}
