import 'dart:math';

import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/core/persistence/homeowner_owner_scope_resolver.dart';
import 'package:app/core/persistence/storage/firestore_safe_json_codec.dart';
import 'package:app/core/sync/sync_scheduler.dart';
import 'package:app/features/estimates/shared/data/datasources/saved_estimates_local_datasource.dart';
import 'package:app/features/estimates/shared/data/local_models/homeowner_estimate_draft_local_model.dart';
import 'package:app/features/estimates/shared/data/local_models/homeowner_saved_estimate_local_model.dart';
import 'package:app/features/estimates/shared/data/services/saved_estimate_cloud_service.dart';
import 'package:app/features/estimates/shared/data/stores/saved_estimates_store.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:app/features/estimates/shared/domain/policies/saved_estimate_persistence_policy.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_estimates_repository.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:app/shared/models/sync_operation.dart';
import 'package:app/shared/models/sync_task_status.dart';
import 'package:drift/drift.dart';

class SavedEstimatesRepositoryImpl implements SavedEstimatesRepository {
  SavedEstimatesRepositoryImpl({
    required SavedEstimatesLocalDatasource localDatasource,
    required HomeownerOwnerScopeResolver ownerScopeResolver,
    required SavedEstimateCloudService cloudService,
    required SavedEstimatesStore store,
    required AppDatabase database,
    required SyncScheduler syncScheduler,
  }) : this._(
         localDatasource,
         ownerScopeResolver,
         cloudService,
         store,
         database,
         syncScheduler,
       );

  SavedEstimatesRepositoryImpl._(
    this._localDatasource,
    this._ownerScopeResolver,
    this._cloudService,
    this._store,
    this._database,
    this._syncScheduler,
  );

  final SavedEstimatesLocalDatasource _localDatasource;
  final HomeownerOwnerScopeResolver _ownerScopeResolver;
  final SavedEstimateCloudService _cloudService;
  final SavedEstimatesStore _store;
  final AppDatabase _database;
  final SyncScheduler _syncScheduler;

  @override
  void clearGlow() => _store.clearGlow();

  @override
  bool get showGlow => _store.estimatesGlowListenable.value;

  @override
  Future<bool> deleteEstimateByDesignId(String designId) async {
    final scope = await _ownerScopeResolver.resolveCurrentScope();
    final existing = await _localDatasource.findSavedEstimate(
      scope: scope,
      localId: designId,
    );
    if (existing == null) {
      return false;
    }

    if (existing.detailPayload['boardEstimateMode'] == true ||
        existing.localId.startsWith('board-estimate-')) {
      await _localDatasource.deleteSavedEstimate(
        scope: scope,
        localId: designId,
      );
      return true;
    }

    if (scope.isGuest ||
        existing.remoteId == null ||
        existing.remoteId!.isEmpty) {
      await _localDatasource.deleteSavedEstimate(
        scope: scope,
        localId: designId,
      );
      return true;
    }

    final now = DateTime.now();
    final next = existing.copyWith(
      syncStatus: EntitySyncStatus.pendingDelete,
      updatedAt: now,
      deletedAt: now,
    );
    await _localDatasource.upsertSavedEstimate(next);
    await _replaceSyncTasksForEstimate(
      ownerScope: scope,
      localId: designId,
      remoteId: existing.remoteId,
      operation: SyncOperation.delete,
      payloadJson: null,
    );
    _syncScheduler.triggerNow();
    return true;
  }

  @override
  Future<void> deleteDraft(String draftId) async {
    final scope = await _ownerScopeResolver.resolveCurrentScope();
    await _localDatasource.deleteEstimateDraft(scope: scope, draftId: draftId);
  }

  @override
  Future<void> refreshCurrentScopeEstimates() async {
    final scope = await _ownerScopeResolver.resolveCurrentScope();
    if (!scope.isUser) return;
    await refreshSavedEstimatesForUser(scope.id);
  }

  @override
  Future<void> refreshSavedEstimatesForUser(String userId) async {
    final scope = HomeownerOwnerScope(
      type: HomeownerOwnerScopeType.user,
      id: userId,
    );
    final remoteDocs = await _cloudService.fetchSavedEstimates(userId);
    final existingRows = await _localDatasource.listSavedEstimates(scope);
    final byLocalId = {for (final row in existingRows) row.localId: row};

    final remoteIds = <String>{};
    for (final doc in remoteDocs) {
      final detailPayload = Map<String, dynamic>.from(doc.data);
      final localId = doc.designId;
      final existing = byLocalId[localId];
      if (existing != null &&
          (existing.detailPayload['boardEstimateMode'] == true ||
              existing.localId.startsWith('board-estimate-'))) {
        detailPayload['boardEstimateMode'] = true;
      }
      final remoteId = doc.id;
      remoteIds.add(remoteId);

      if (existing != null &&
          (existing.syncStatus == EntitySyncStatus.pendingCreate ||
              existing.syncStatus == EntitySyncStatus.pendingUpdate ||
              existing.syncStatus == EntitySyncStatus.pendingDelete)) {
        final patched = existing.copyWith(
          remoteId: remoteId,
          syncedAt: DateTime.now(),
        );
        await _localDatasource.upsertSavedEstimate(patched);
        continue;
      }

      final title = (detailPayload['title'] ?? 'Estimate').toString().trim();
      final syncedAt = DateTime.now();
      final createdAt = existing?.createdAt ?? syncedAt;
      final updatedAt = _extractUpdatedAt(detailPayload) ?? syncedAt;
      final folderIconId = _extractFolderIconId(detailPayload);
      final flowLabel = (detailPayload['type'] ?? '').toString().trim();
      final model = HomeownerSavedEstimateLocalModel(
        localId: localId,
        ownerScope: scope,
        remoteId: remoteId,
        title: title.isEmpty ? 'Estimate' : title,
        folderIconId: folderIconId,
        flowLabel: flowLabel.isEmpty ? null : flowLabel,
        detailPayload: detailPayload,
        syncStatus: EntitySyncStatus.synced,
        createdAt: createdAt,
        updatedAt: updatedAt,
        syncedAt: syncedAt,
      );
      await _localDatasource.upsertSavedEstimate(model);
    }

    await _localDatasource.deleteSyncedRowsMissingFromRemote(
      scope: scope,
      remoteIds: remoteIds,
    );
  }

  @override
  Future<void> saveDraft({
    required String draftId,
    required String flowType,
    required String draftKey,
    required Map<String, dynamic> payload,
    String? linkedEstimateLocalId,
  }) async {
    final scope = await _ownerScopeResolver.resolveCurrentScope();
    final existing = await _localDatasource.findEstimateDraft(
      scope: scope,
      draftId: draftId,
    );
    final now = DateTime.now();
    final model = HomeownerEstimateDraftLocalModel(
      draftId: draftId,
      ownerScope: scope,
      flowType: flowType,
      draftKey: draftKey,
      linkedEstimateLocalId: linkedEstimateLocalId,
      payload: payload,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _localDatasource.upsertEstimateDraft(model);
  }

  @override
  Future<void> saveEstimate({
    required String designId,
    required String title,
    String? folderIconId,
    String? flowLabel,
    String? lengthText,
    String? heightText,
    String? pillarOption,
    String? previewImageAsset,
    String? productId,
    String? inspirationDesignId,
    String? productDescription,
    double? materialPricePerSqft,
    Map<String, dynamic>? detailPayload,
    bool triggerGlow = true,
  }) async {
    final scope = await _ownerScopeResolver.resolveCurrentScope();
    final now = DateTime.now();
    final existing = await _localDatasource.findSavedEstimate(
      scope: scope,
      localId: designId,
    );
    final payload = Map<String, dynamic>.from(
      detailPayload ??
          _buildFallbackPayload(
            designId: designId,
            title: title,
            flowLabel: flowLabel,
            lengthText: lengthText,
            heightText: heightText,
            pillarOption: pillarOption,
            previewImageAsset: previewImageAsset,
            productId: productId,
            inspirationDesignId: inspirationDesignId,
            productDescription: productDescription,
            materialPricePerSqft: materialPricePerSqft,
          ),
    );
    final nextTitle = title.trim().isEmpty ? 'Estimate' : title.trim();
    final nextFolderIconId = folderIconId ?? _extractFolderIconId(payload);
    final nextFlowLabel = flowLabel?.trim().isNotEmpty == true
        ? flowLabel!.trim()
        : (payload['type'] ?? '').toString().trim();
    payload['designId'] ??= designId;
    payload['title'] ??= nextTitle;
    if (nextFlowLabel.isNotEmpty) {
      payload['type'] ??= nextFlowLabel;
    }
    if (nextFolderIconId != null && nextFolderIconId.isNotEmpty) {
      payload['folderIconId'] ??= nextFolderIconId;
    }
    final boardEstimateMode = SavedEstimatePersistencePolicy.isBoardOnly(
      designId: designId,
      detailPayload: payload,
    );
    if (boardEstimateMode) {
      payload['boardEstimateMode'] = true;
    }
    final shouldSyncToCloud = SavedEstimatePersistencePolicy.shouldSyncToCloud(
      isSignedInUser: scope.isUser,
      designId: designId,
      detailPayload: payload,
    );
    final syncStatus = shouldSyncToCloud
        ? (existing == null || existing.remoteId == null
              ? EntitySyncStatus.pendingCreate
              : EntitySyncStatus.pendingUpdate)
        : EntitySyncStatus.synced;
    final model = HomeownerSavedEstimateLocalModel(
      localId: designId,
      ownerScope: scope,
      remoteId: existing?.remoteId,
      title: nextTitle,
      folderIconId: nextFolderIconId,
      flowLabel: nextFlowLabel.isEmpty ? null : nextFlowLabel,
      detailPayload: payload,
      syncStatus: syncStatus,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      syncedAt: shouldSyncToCloud ? existing?.syncedAt : now,
    );
    await _localDatasource.upsertSavedEstimate(model);
    if (triggerGlow) {
      _store.triggerGlow();
    }
    if (boardEstimateMode) {
      await _cancelSyncTasksForEstimate(ownerScope: scope, localId: designId);
    } else if (shouldSyncToCloud) {
      await _replaceSyncTasksForEstimate(
        ownerScope: scope,
        localId: designId,
        remoteId: existing?.remoteId,
        operation: existing == null || existing.remoteId == null
            ? SyncOperation.create
            : SyncOperation.update,
        payloadJson: encodeFirestoreSafeJson(payload),
      );
      _syncScheduler.triggerNow();
    }
  }

  @override
  Stream<List<EstimateDraft>> watchCurrentScopeDrafts({
    String? flowType,
  }) async* {
    final scope = await _ownerScopeResolver.resolveCurrentScope();
    yield* _localDatasource
        .watchEstimateDrafts(scope, flowType: flowType)
        .map(
          (rows) => rows
              .map(
                (row) => EstimateDraft(
                  draftId: row.draftId,
                  flowType: row.flowType,
                  draftKey: row.draftKey,
                  linkedEstimateLocalId: row.linkedEstimateLocalId,
                  payload: row.payload,
                  createdAt: row.createdAt,
                  updatedAt: row.updatedAt,
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Stream<List<SavedEstimate>> watchCurrentScopeEstimates() async* {
    final scope = await _ownerScopeResolver.resolveCurrentScope();
    yield* _watchScope(scope);
  }

  @override
  Stream<List<SavedEstimate>> watchSavedEstimatesForUser(String userId) {
    return _watchScope(
      HomeownerOwnerScope(type: HomeownerOwnerScopeType.user, id: userId),
    );
  }

  Stream<List<SavedEstimate>> _watchScope(HomeownerOwnerScope scope) {
    return _localDatasource
        .watchSavedEstimates(scope)
        .map(
          (rows) => rows
              .map(
                (row) => SavedEstimate(
                  designId: row.localId,
                  remoteId: row.remoteId,
                  title: row.title,
                  folderIconId: row.folderIconId,
                  flowLabel: row.flowLabel,
                  detailPayload: row.detailPayload,
                  syncStatus: row.syncStatus,
                  createdAt: row.createdAt,
                  updatedAt: row.updatedAt,
                ),
              )
              .toList(growable: false),
        );
  }

  Future<void> _replaceSyncTasksForEstimate({
    required HomeownerOwnerScope ownerScope,
    required String localId,
    required String? remoteId,
    required SyncOperation operation,
    required String? payloadJson,
  }) async {
    final now = DateTime.now();
    await _database.transaction(() async {
      await (_database.delete(_database.syncTaskRecords)..where(
            (row) =>
                row.ownerScopeType.equals(ownerScope.scopeTypeValue) &
                row.ownerScopeId.equals(ownerScope.id) &
                row.entityType.equals(_savedEstimateEntityType) &
                row.entityLocalId.equals(localId) &
                row.status.isNotIn(<String>[
                  SyncTaskStatus.completed.name,
                  SyncTaskStatus.cancelled.name,
                ]),
          ))
          .go();
      await _database
          .into(_database.syncTaskRecords)
          .insert(
            SyncTaskRecordsCompanion.insert(
              id: _generateTaskId(),
              ownerScopeType: ownerScope.scopeTypeValue,
              ownerScopeId: ownerScope.id,
              entityType: _savedEstimateEntityType,
              entityLocalId: localId,
              operation: operation.name,
              status: SyncTaskStatus.pending.name,
              idempotencyKey: ownerScope.idempotencyKey(
                entityType: _savedEstimateEntityType,
                localId: localId,
              ),
              createdAt: now,
              updatedAt: now,
              remoteId: Value(remoteId),
              payloadJson: Value(payloadJson),
            ),
          );
    });
  }

  Future<void> _cancelSyncTasksForEstimate({
    required HomeownerOwnerScope ownerScope,
    required String localId,
  }) {
    return (_database.delete(_database.syncTaskRecords)..where(
          (row) =>
              row.ownerScopeType.equals(ownerScope.scopeTypeValue) &
              row.ownerScopeId.equals(ownerScope.id) &
              row.entityType.equals(_savedEstimateEntityType) &
              row.entityLocalId.equals(localId) &
              row.status.isNotIn(<String>[
                SyncTaskStatus.completed.name,
                SyncTaskStatus.cancelled.name,
              ]),
        ))
        .go();
  }

  String? _extractFolderIconId(Map<String, dynamic> payload) {
    final raw = payload['folderIconId']?.toString().trim();
    if (raw != null && raw.isNotEmpty) return raw;
    final nested = payload['folder_icon_id']?.toString().trim();
    if (nested != null && nested.isNotEmpty) return nested;
    return null;
  }

  DateTime? _extractUpdatedAt(Map<String, dynamic> payload) {
    final updatedAt = payload['updatedAt'];
    if (updatedAt is DateTime) return updatedAt;
    try {
      return updatedAt?.toDate() as DateTime?;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _buildFallbackPayload({
    required String designId,
    required String title,
    String? flowLabel,
    String? lengthText,
    String? heightText,
    String? pillarOption,
    String? previewImageAsset,
    String? productId,
    String? inspirationDesignId,
    String? productDescription,
    double? materialPricePerSqft,
  }) {
    final payload = <String, dynamic>{
      'designId': designId,
      'title': title,
      'type': flowLabel ?? 'Estimate',
    };
    if (lengthText != null) payload['lengthText'] = lengthText;
    if (heightText != null) payload['heightText'] = heightText;
    if (pillarOption != null) payload['pillarOption'] = pillarOption;
    if (previewImageAsset != null) {
      payload['previewImageAsset'] = previewImageAsset;
    }
    if (productId != null) payload['productId'] = productId;
    if (inspirationDesignId != null) {
      payload['inspirationDesignId'] = inspirationDesignId;
    }
    if (productDescription != null) {
      payload['productDescription'] = productDescription;
    }
    if (materialPricePerSqft != null) {
      payload['materialPricePerSqft'] = materialPricePerSqft;
    }
    return payload;
  }

  static const _savedEstimateEntityType = 'saved_estimate';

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
