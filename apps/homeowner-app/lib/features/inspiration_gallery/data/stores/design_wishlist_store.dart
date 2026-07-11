import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/core/persistence/homeowner_offline_bootstrap.dart';
import 'package:app/core/sync/sync_scheduler.dart';
import 'package:app/features/inspiration_gallery/data/datasources/saved_designs_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/local_models/homeowner_saved_design_local_model.dart';
import 'package:app/features/inspiration_gallery/data/services/design_wishlist_cloud_service.dart';
import 'package:app/features/inspiration_gallery/data/sync/saved_design_sync_handler.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:app/shared/models/sync_operation.dart';
import 'package:app/shared/models/sync_task_status.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

List<Map<String, String?>> _parseSavedDesignRowsIsolate(List<String> strings) {
  final rows = <Map<String, String?>>[];
  for (final item in strings) {
    final trimmed = item.trim();
    if (trimmed.isEmpty) {
      continue;
    }
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) {
        continue;
      }
      final data = Map<String, dynamic>.from(decoded);
      final id = data['i']?.toString();
      if (id == null || id.isEmpty) {
        continue;
      }
      rows.add({
        'id': id,
        't': data['t']?.toString() ?? '',
        'u': data['u']?.toString() ?? '',
        'p': data['p']?.toString(),
      });
    } catch (_) {
      rows.add({'id': trimmed, 't': 'Saved design', 'u': '', 'p': null});
    }
  }
  return rows;
}

class SavedDesignMeta {
  const SavedDesignMeta({
    required this.title,
    this.previewImageUrl = '',
    this.productId,
  });

  final String title;
  final String previewImageUrl;
  final String? productId;
}

class DesignWishlist {
  DesignWishlist._();

  static final DesignWishlist instance = DesignWishlist._();

  static const firestoreField = 'savedDesignStrings';
  static const savedDesignEntityType = 'saved_design';

  final ValueNotifier<Map<String, SavedDesignMeta>> _savedDesigns =
      ValueNotifier<Map<String, SavedDesignMeta>>({});

  SavedDesignsLocalDatasource? _localDatasource;
  DesignWishlistCloudService? _cloudService;
  SyncScheduler? _syncScheduler;
  AppDatabase? _database;
  SavedDesignSyncHandler? _syncHandler;
  StreamSubscription<List<HomeownerSavedDesignLocalModel>>? _localSubscription;
  VoidCallback? _scopeListener;
  bool _started = false;
  bool _syncHandlerRegistered = false;
  HomeownerOwnerScope? _activeScope;

  ValueListenable<Map<String, SavedDesignMeta>> get savedDesignsListenable =>
      _savedDesigns;

  bool isSaved(String designId) => _savedDesigns.value.containsKey(designId);

  void ensureFirebaseSyncStarted() {
    if (_started) {
      return;
    }
    _started = true;
    _configureDependencies();
    final resolver = HomeownerOfflineBootstrap.instance.ownerScopeResolver;
    _scopeListener = () {
      final scope = resolver.currentScopeNotifier.value;
      if (scope != null) {
        unawaited(_bindScope(scope));
      }
    };
    resolver.currentScopeNotifier.addListener(_scopeListener!);
    final currentScope = resolver.currentScopeNotifier.value;
    if (currentScope != null) {
      unawaited(_bindScope(currentScope));
    }
  }

  void _configureDependencies() {
    final bootstrap = HomeownerOfflineBootstrap.instance;
    _localDatasource ??= SavedDesignsLocalDatasource(bootstrap.database);
    _cloudService ??= const DesignWishlistCloudService();
    _syncScheduler ??= bootstrap.syncScheduler;
    _database ??= bootstrap.database;
    _syncHandler ??= SavedDesignSyncHandler(
      localDatasource: _localDatasource!,
      ownerScopeResolver: bootstrap.ownerScopeResolver,
      cloudService: _cloudService!,
    );
    if (!_syncHandlerRegistered) {
      bootstrap.syncHandlerRegistry.register(_syncHandler!);
      _syncHandlerRegistered = true;
    }
  }

  Future<void> _bindScope(HomeownerOwnerScope scope) async {
    if (_activeScope?.type == scope.type && _activeScope?.id == scope.id) {
      return;
    }
    _activeScope = scope;
    await _localSubscription?.cancel();
    _localSubscription = _localDatasource!.watchSavedDesigns(scope).listen((
      rows,
    ) {
      final next = <String, SavedDesignMeta>{};
      for (final row in rows) {
        next[row.designId] = SavedDesignMeta(
          title: row.title,
          previewImageUrl: row.previewImageUrl,
          productId: row.productId,
        );
      }
      _savedDesigns.value = next;
    });
    if (scope.isUser) {
      unawaited(refreshSavedDesignsForUser(scope.id));
    }
  }

  static String encodeEntry(String designId, SavedDesignMeta meta) {
    final map = <String, dynamic>{
      'i': designId,
      't': meta.title,
      'u': meta.previewImageUrl,
      if (meta.productId != null && meta.productId!.trim().isNotEmpty)
        'p': meta.productId,
    };
    return jsonEncode(map);
  }

  static MapEntry<String, SavedDesignMeta>? decodeEntry(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map) {
        return null;
      }
      final id = decoded['i']?.toString();
      if (id == null || id.isEmpty) {
        return null;
      }
      final title = decoded['t']?.toString() ?? '';
      final url = decoded['u']?.toString() ?? '';
      final pid = decoded['p']?.toString();
      return MapEntry(
        id,
        SavedDesignMeta(
          title: title,
          previewImageUrl: url,
          productId: (pid != null && pid.isNotEmpty) ? pid : null,
        ),
      );
    } catch (_) {
      return MapEntry(trimmed, const SavedDesignMeta(title: 'Saved design'));
    }
  }

  void toggle({
    required String designId,
    required String title,
    String previewImageUrl = '',
    String? productId,
  }) {
    unawaited(
      _toggleAsync(
        designId: designId,
        title: title,
        previewImageUrl: previewImageUrl,
        productId: productId,
      ),
    );
  }

  Future<void> _toggleAsync({
    required String designId,
    required String title,
    required String previewImageUrl,
    String? productId,
  }) async {
    _configureDependencies();
    final scope = await HomeownerOfflineBootstrap.instance.ownerScopeResolver
        .resolveCurrentScope();
    final existing = await _localDatasource!.findSavedDesign(
      scope: scope,
      designId: designId,
    );
    final now = DateTime.now();
    if (existing != null && !existing.isDeleted) {
      if (scope.isGuest ||
          existing.remoteId == null ||
          existing.remoteId!.isEmpty ||
          existing.syncStatus == EntitySyncStatus.pendingCreate) {
        await _localDatasource!.deleteSavedDesign(scope: scope, designId: designId);
      } else {
        await _localDatasource!.upsertSavedDesign(
          existing.copyWith(
            syncStatus: EntitySyncStatus.pendingDelete,
            updatedAt: now,
            deletedAt: now,
          ),
        );
        await _replaceSyncTasksForDesign(
          ownerScope: scope,
          designId: designId,
          remoteId: existing.remoteId,
          operation: SyncOperation.delete,
        );
      }
      return;
    }

    final model = HomeownerSavedDesignLocalModel(
      designId: designId,
      ownerScope: scope,
      remoteId: existing?.remoteId,
      title: title.trim().isEmpty ? 'Saved design' : title.trim(),
      previewImageUrl: previewImageUrl.trim(),
      productId: productId?.trim().isEmpty ?? true ? null : productId?.trim(),
      syncStatus: scope.isUser
          ? (existing?.remoteId == null
                ? EntitySyncStatus.pendingCreate
                : EntitySyncStatus.pendingUpdate)
          : EntitySyncStatus.synced,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      syncedAt: scope.isUser ? existing?.syncedAt : now,
      deletedAt: null,
    );
    await _localDatasource!.upsertSavedDesign(model);
    if (scope.isUser) {
      await _replaceSyncTasksForDesign(
        ownerScope: scope,
        designId: designId,
        remoteId: existing?.remoteId,
        operation: existing?.remoteId == null
            ? SyncOperation.create
            : SyncOperation.update,
      );
    }
  }

  Future<void> refreshCurrentScopeSavedDesigns() async {
    _configureDependencies();
    final scope = await HomeownerOfflineBootstrap.instance.ownerScopeResolver
        .resolveCurrentScope();
    if (!scope.isUser) {
      return;
    }
    await refreshSavedDesignsForUser(scope.id);
  }

  Future<void> refreshSavedDesignsForUser(String userId) async {
    _configureDependencies();
    final scope = HomeownerOwnerScope(
      type: HomeownerOwnerScopeType.user,
      id: userId,
    );
    try {
      final strings = await _cloudService!.fetchSavedDesignStrings(userId);
      final rows = await compute(_parseSavedDesignRowsIsolate, strings);
      final existingRows = await _localDatasource!.listSavedDesigns(
        scope,
        includeDeleted: true,
      );
      final byDesignId = {for (final row in existingRows) row.designId: row};
      final remoteIds = <String>{};
      for (final row in rows) {
        final designId = row['id'];
        if (designId == null || designId.isEmpty) {
          continue;
        }
        remoteIds.add(designId);
        final existing = byDesignId[designId];
        if (existing != null &&
            (existing.syncStatus == EntitySyncStatus.pendingCreate ||
                existing.syncStatus == EntitySyncStatus.pendingUpdate ||
                existing.syncStatus == EntitySyncStatus.pendingDelete)) {
          await _localDatasource!.upsertSavedDesign(
            existing.copyWith(remoteId: designId, syncedAt: DateTime.now()),
          );
          continue;
        }
        final now = DateTime.now();
        await _localDatasource!.upsertSavedDesign(
          HomeownerSavedDesignLocalModel(
            designId: designId,
            ownerScope: scope,
            remoteId: designId,
            title: row['t']?.trim().isNotEmpty == true
                ? row['t']!.trim()
                : 'Saved design',
            previewImageUrl: row['u']?.trim() ?? '',
            productId: row['p']?.trim().isNotEmpty == true
                ? row['p']!.trim()
                : null,
            syncStatus: EntitySyncStatus.synced,
            createdAt: existing?.createdAt ?? now,
            updatedAt: now,
            syncedAt: now,
          ),
        );
      }
      await _localDatasource!.deleteSyncedRowsMissingFromRemote(
        scope: scope,
        remoteIds: remoteIds,
      );
    } catch (error, stackTrace) {
      HomeownerLogger.warning(
        'saved_design_refresh_failed',
        <String, Object?>{
          'feature': 'gallery',
          'route': 'saved_design_wishlist',
          'uid': userId,
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _replaceSyncTasksForDesign({
    required HomeownerOwnerScope ownerScope,
    required String designId,
    required String? remoteId,
    required SyncOperation operation,
  }) async {
    final now = DateTime.now();
    await _database!.transaction(() async {
      await (_database!.delete(_database!.syncTaskRecords)..where(
            (row) =>
                row.ownerScopeType.equals(ownerScope.scopeTypeValue) &
                row.ownerScopeId.equals(ownerScope.id) &
                row.entityType.equals(savedDesignEntityType) &
                row.entityLocalId.equals(designId) &
                row.status.isNotIn(<String>[
                  SyncTaskStatus.completed.name,
                  SyncTaskStatus.cancelled.name,
                ]),
          ))
          .go();
      await _database!.into(_database!.syncTaskRecords).insert(
            SyncTaskRecordsCompanion.insert(
              id: _generateTaskId(),
              ownerScopeType: ownerScope.scopeTypeValue,
              ownerScopeId: ownerScope.id,
              entityType: savedDesignEntityType,
              entityLocalId: designId,
              operation: operation.name,
              status: SyncTaskStatus.pending.name,
              idempotencyKey: ownerScope.idempotencyKey(
                entityType: savedDesignEntityType,
                localId: designId,
              ),
              createdAt: now,
              updatedAt: now,
              remoteId: Value(remoteId),
            ),
          );
    });
    _syncScheduler?.triggerNow();
  }

  String _generateTaskId() {
    const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random.secure();
    final buffer = StringBuffer('sync_');
    for (var index = 0; index < 20; index++) {
      buffer.write(alphabet[random.nextInt(alphabet.length)]);
    }
    return buffer.toString();
  }
}
