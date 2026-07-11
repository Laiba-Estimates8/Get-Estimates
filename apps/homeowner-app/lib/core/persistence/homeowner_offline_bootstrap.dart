import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/core/persistence/homeowner_owner_scope_resolver.dart';
import 'package:app/core/persistence/storage/homeowner_hive_storage.dart';
import 'package:app/core/sync/sync_backoff_policy.dart';
import 'package:app/core/sync/sync_handler_registry.dart';
import 'package:app/core/sync/sync_manager.dart';
import 'package:app/core/sync/sync_queue.dart';
import 'package:app/core/sync/sync_scheduler.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';

class HomeownerOfflineBootstrap {
  HomeownerOfflineBootstrap._();

  static final HomeownerOfflineBootstrap instance =
      HomeownerOfflineBootstrap._();

  Future<void>? _initializing;

  late final HomeownerHiveStorage hiveStorage;
  late final HomeownerOwnerScopeResolver ownerScopeResolver;
  late final AppDatabase database;
  late final SyncHandlerRegistry syncHandlerRegistry;
  late final DriftSyncQueue syncQueue;
  late final SyncManager syncManager;
  late final SyncScheduler syncScheduler;

  Future<void> ensureInitialized() {
    _initializing ??= _initialize();
    return _initializing!;
  }

  Future<void> _initialize() async {
    hiveStorage = await HomeownerHiveStorage.initialize();
    ownerScopeResolver = HomeownerOwnerScopeResolver(
      hiveStorage: hiveStorage,
    );
    await ownerScopeResolver.ensureInitialized();

    database = AppDatabase();
    await database.ensureReady();

    syncHandlerRegistry = SyncHandlerRegistry();
    syncQueue = DriftSyncQueue(database);
    syncManager = SyncManager(
      queue: syncQueue,
      handlerRegistry: syncHandlerRegistry,
      backoffPolicy: const ExponentialSyncBackoffPolicy(),
    );
    syncScheduler = SyncScheduler(syncManager: syncManager);
    syncScheduler.start();
  }

  Future<void> clearUserScopedData(String userId) async {
    final trimmed = userId.trim();
    if (trimmed.isEmpty) {
      return;
    }
    await ensureInitialized();
    await database.clearHomeownerBusinessDataForOwnerScope(
      HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.user,
        id: trimmed,
      ),
    );
  }
}
