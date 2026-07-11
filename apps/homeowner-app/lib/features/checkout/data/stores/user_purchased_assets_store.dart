import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/core/persistence/homeowner_offline_bootstrap.dart';
import 'package:app/core/sync/sync_scheduler.dart';
import 'package:app/features/checkout/data/datasources/purchased_assets_local_datasource.dart';
import 'package:app/features/checkout/data/local_models/homeowner_purchased_asset_local_model.dart';
import 'package:app/features/checkout/data/services/purchased_assets_cloud_service.dart';
import 'package:app/features/checkout/data/stores/architecture_layout_unlock_store.dart';
import 'package:app/features/checkout/data/sync/purchased_asset_sync_handler.dart';
import 'package:app/features/checkout/domain/entities/checkout_cart_item.dart';
import 'package:app/features/checkout/domain/support/architecture_payment_terms.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:app/shared/models/sync_operation.dart';
import 'package:app/shared/models/sync_task_status.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

final _purchasedAssetPkrFormatter = NumberFormat('#,##0');

String? purchasedAssetTerm2RemainingLabel(PurchasedAssetMeta? meta) {
  if (meta == null || !meta.hasOutstandingArchitectureTerm2) {
    return null;
  }
  final amount = meta.architectureTerm2RemainingPkr;
  if (amount <= 0) {
    return null;
  }
  return 'PKR ${_purchasedAssetPkrFormatter.format(amount)} Remaining';
}

List<Map<String, String?>> _parsePurchasedAssetRowsIsolate(List<String> strings) {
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
      final productId = data['p']?.toString().trim();
      if (productId == null || productId.isEmpty) {
        continue;
      }
      rows.add({
        'p': productId,
        't': data['t']?.toString() ?? '',
        's': data['s']?.toString() ?? '',
        'u': data['u']?.toString() ?? '',
        'a': data['a']?.toString(),
        'c': data['c']?.toString(),
        'cat': data['cat']?.toString(),
        'pt': data['pt']?.toString(),
        'fp': data['fp']?.toString(),
      });
    } catch (_) {
      continue;
    }
  }
  return rows;
}

List<int> _parsePaidArchitectureTerms(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return const <int>[];
  }
  final terms = <int>{};
  for (final part in raw.split(',')) {
    final value = int.tryParse(part.trim());
    if (value == null) {
      continue;
    }
    if (value == 1 || value == 2) {
      terms.add(value);
    }
  }
  final result = terms.toList()..sort();
  return result;
}

class PurchasedAssetMeta {
  const PurchasedAssetMeta({
    required this.productId,
    required this.title,
    this.subtitle = '',
    this.previewImageUrl = '',
    this.purchasedAtMs,
    this.unitPricePkr,
    this.categoryId,
    this.paidArchitectureTerms = const [],
    this.architectureFullPricePkr,
  });

  final String productId;
  final String title;
  final String subtitle;
  final String previewImageUrl;
  final int? purchasedAtMs;
  final int? unitPricePkr;
  final String? categoryId;
  final List<int> paidArchitectureTerms;
  final int? architectureFullPricePkr;

  bool get isArchitecture => categoryId == 'architecture';
  bool get hasPaidArchitectureTerm1 => paidArchitectureTerms.contains(1);
  bool get hasPaidArchitectureTerm2 => paidArchitectureTerms.contains(2);
  bool get hasOutstandingArchitectureTerm2 =>
      isArchitecture && hasPaidArchitectureTerm1 && !hasPaidArchitectureTerm2;

  int get architectureTerm2RemainingPkr {
    final fullPrice = architectureFullPricePkr ?? unitPricePkr ?? 0;
    if (fullPrice <= 0) {
      return 0;
    }
    return architecturePaymentTermAmount(
      fullPrice,
      ArchitecturePaymentTerm.term2,
    );
  }
}

class PurchasedAssetsStore {
  PurchasedAssetsStore._();

  static final PurchasedAssetsStore instance = PurchasedAssetsStore._();

  static const firestoreField = 'purchasedAssetStrings';
  static const purchasedAssetEntityType = 'purchased_asset';

  final ValueNotifier<Map<String, PurchasedAssetMeta>> _assets =
      ValueNotifier<Map<String, PurchasedAssetMeta>>({});

  PurchasedAssetsLocalDatasource? _localDatasource;
  PurchasedAssetsCloudService? _cloudService;
  SyncScheduler? _syncScheduler;
  AppDatabase? _database;
  PurchasedAssetSyncHandler? _syncHandler;
  StreamSubscription<List<HomeownerPurchasedAssetLocalModel>>?
  _localSubscription;
  VoidCallback? _scopeListener;
  bool _started = false;
  bool _syncHandlerRegistered = false;
  HomeownerOwnerScope? _activeScope;

  ValueListenable<Map<String, PurchasedAssetMeta>> get assetsListenable =>
      _assets;

  PurchasedAssetMeta? metaFor(String productId) {
    final id = productId.trim();
    if (id.isEmpty) {
      return null;
    }
    return _assets.value[id];
  }

  bool ownsProduct(String productId) {
    final id = productId.trim();
    if (id.isEmpty) {
      return false;
    }
    return _assets.value.containsKey(id);
  }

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
    _localDatasource ??= PurchasedAssetsLocalDatasource(bootstrap.database);
    _cloudService ??= const PurchasedAssetsCloudService();
    _syncScheduler ??= bootstrap.syncScheduler;
    _database ??= bootstrap.database;
    _syncHandler ??= PurchasedAssetSyncHandler(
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
    _localSubscription = _localDatasource!.watchPurchasedAssets(scope).listen((
      rows,
    ) {
      final next = <String, PurchasedAssetMeta>{};
      for (final row in rows) {
        next[row.productId] = PurchasedAssetMeta(
          productId: row.productId,
          title: row.title,
          subtitle: row.subtitle,
          previewImageUrl: row.previewImageUrl,
          purchasedAtMs: row.purchasedAt?.millisecondsSinceEpoch,
          unitPricePkr: row.unitPricePkr,
          categoryId: row.categoryId,
          paidArchitectureTerms: row.paidArchitectureTerms,
          architectureFullPricePkr: row.architectureFullPricePkr,
        );
      }
      _assets.value = next;
      unawaited(
        ArchitectureLayoutUnlockStore.instance.unlockAfterPaidCheckout(
          next.keys,
        ),
      );
    });
    if (scope.isUser) {
      unawaited(refreshPurchasedAssetsForUser(scope.id));
    }
  }

  static String encodeEntry(PurchasedAssetMeta meta) {
    final paidTerms = meta.paidArchitectureTerms.toSet().toList()..sort();
    final map = <String, dynamic>{
      'p': meta.productId,
      't': meta.title,
      if (meta.subtitle.trim().isNotEmpty) 's': meta.subtitle.trim(),
      if (meta.previewImageUrl.trim().isNotEmpty)
        'u': meta.previewImageUrl.trim(),
      if (meta.purchasedAtMs != null) 'a': meta.purchasedAtMs,
      if (meta.unitPricePkr != null) 'c': meta.unitPricePkr,
      if (meta.categoryId != null && meta.categoryId!.trim().isNotEmpty)
        'cat': meta.categoryId!.trim(),
      if (paidTerms.isNotEmpty) 'pt': paidTerms.join(','),
      if (meta.architectureFullPricePkr != null)
        'fp': meta.architectureFullPricePkr,
    };
    return jsonEncode(map);
  }

  static String encodeLocalModel(HomeownerPurchasedAssetLocalModel model) {
    return encodeEntry(
      PurchasedAssetMeta(
        productId: model.productId,
        title: model.title,
        subtitle: model.subtitle,
        previewImageUrl: model.previewImageUrl,
        purchasedAtMs: model.purchasedAt?.millisecondsSinceEpoch,
        unitPricePkr: model.unitPricePkr,
        categoryId: model.categoryId,
        paidArchitectureTerms: model.paidArchitectureTerms,
        architectureFullPricePkr: model.architectureFullPricePkr,
      ),
    );
  }

  Future<void> addFromCheckoutItems(
    Iterable<CartItem> items, {
    ArchitecturePaymentTerm? architectureTermPaid,
  }) async {
    _configureDependencies();
    final scope = await HomeownerOfflineBootstrap.instance.ownerScopeResolver
        .resolveCurrentScope();
    final now = DateTime.now();
    final changedProductIds = <String>[];
    for (final item in items) {
      final productId = item.id.trim();
      if (productId.isEmpty) {
        continue;
      }
      final existing = await _localDatasource!.findPurchasedAsset(
        scope: scope,
        productId: productId,
      );
      final paidTerms = {...?existing?.paidArchitectureTerms};
      if (item.isArchitecture && architectureTermPaid != null) {
        paidTerms.add(architectureTermPaid.termIndex);
      }
      final model = HomeownerPurchasedAssetLocalModel(
        productId: productId,
        ownerScope: scope,
        remoteId: existing?.remoteId,
        title: item.title.trim().isEmpty
            ? (existing?.title ?? 'Purchased design')
            : item.title.trim(),
        subtitle: item.subtitle.trim().isNotEmpty
            ? item.subtitle.trim()
            : (existing?.subtitle ?? ''),
        previewImageUrl: (item.previewImageUrl ?? '').trim().isNotEmpty
            ? item.previewImageUrl!.trim()
            : (existing?.previewImageUrl ?? ''),
        purchasedAt: existing?.purchasedAt ?? now,
        unitPricePkr: item.unitPricePkr > 0
            ? item.unitPricePkr
            : existing?.unitPricePkr,
        categoryId: item.categoryId ?? existing?.categoryId,
        paidArchitectureTerms: paidTerms.toList()..sort(),
        architectureFullPricePkr: item.isArchitecture
            ? item.linePricePkr
            : existing?.architectureFullPricePkr,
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
      await _localDatasource!.upsertPurchasedAsset(model);
      changedProductIds.add(productId);
      if (scope.isUser) {
        await _replaceSyncTasksForAsset(
          ownerScope: scope,
          productId: productId,
          remoteId: existing?.remoteId,
          operation: existing?.remoteId == null
              ? SyncOperation.create
              : SyncOperation.update,
        );
      }
    }
    if (changedProductIds.isNotEmpty) {
      await ArchitectureLayoutUnlockStore.instance.unlockAfterPaidCheckout(
        changedProductIds,
      );
    }
  }

  Future<void> refreshCurrentScopePurchasedAssets() async {
    _configureDependencies();
    final scope = await HomeownerOfflineBootstrap.instance.ownerScopeResolver
        .resolveCurrentScope();
    if (!scope.isUser) {
      return;
    }
    await refreshPurchasedAssetsForUser(scope.id);
  }

  Future<void> refreshPurchasedAssetsForUser(String userId) async {
    _configureDependencies();
    final scope = HomeownerOwnerScope(
      type: HomeownerOwnerScopeType.user,
      id: userId,
    );
    try {
      final strings = await _cloudService!.fetchPurchasedAssetStrings(userId);
      final rows = await compute(_parsePurchasedAssetRowsIsolate, strings);
      final existingRows = await _localDatasource!.listPurchasedAssets(scope);
      final byProductId = {for (final row in existingRows) row.productId: row};
      final remoteIds = <String>{};
      for (final row in rows) {
        final productId = row['p'];
        if (productId == null || productId.isEmpty) {
          continue;
        }
        remoteIds.add(productId);
        final existing = byProductId[productId];
        if (existing != null &&
            (existing.syncStatus == EntitySyncStatus.pendingCreate ||
                existing.syncStatus == EntitySyncStatus.pendingUpdate)) {
          await _localDatasource!.upsertPurchasedAsset(
            existing.copyWith(remoteId: productId, syncedAt: DateTime.now()),
          );
          continue;
        }
        final purchasedAtMs = int.tryParse(row['a'] ?? '');
        final unitPricePkr = int.tryParse(row['c'] ?? '');
        final architectureFullPricePkr = int.tryParse(row['fp'] ?? '');
        final now = DateTime.now();
        await _localDatasource!.upsertPurchasedAsset(
          HomeownerPurchasedAssetLocalModel(
            productId: productId,
            ownerScope: scope,
            remoteId: productId,
            title: row['t']?.trim().isNotEmpty == true
                ? row['t']!.trim()
                : 'Purchased design',
            subtitle: row['s']?.trim() ?? '',
            previewImageUrl: row['u']?.trim() ?? '',
            purchasedAt: purchasedAtMs == null
                ? existing?.purchasedAt ?? now
                : DateTime.fromMillisecondsSinceEpoch(purchasedAtMs),
            unitPricePkr: unitPricePkr ?? existing?.unitPricePkr,
            categoryId: row['cat']?.trim().isNotEmpty == true
                ? row['cat']!.trim()
                : existing?.categoryId,
            paidArchitectureTerms: _parsePaidArchitectureTerms(row['pt']),
            architectureFullPricePkr:
                architectureFullPricePkr ?? existing?.architectureFullPricePkr,
            syncStatus: EntitySyncStatus.synced,
            createdAt: existing?.createdAt ?? now,
            updatedAt: now,
            syncedAt: now,
            deletedAt: null,
          ),
        );
      }
      await _localDatasource!.deleteSyncedRowsMissingFromRemote(
        scope: scope,
        remoteIds: remoteIds,
      );
    } catch (error, stackTrace) {
      HomeownerLogger.warning(
        'purchased_assets_refresh_failed',
        <String, Object?>{
          'feature': 'checkout',
          'route': 'purchased_assets_store',
          'uid': userId,
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _replaceSyncTasksForAsset({
    required HomeownerOwnerScope ownerScope,
    required String productId,
    required String? remoteId,
    required SyncOperation operation,
  }) async {
    final now = DateTime.now();
    await _database!.transaction(() async {
      await (_database!.delete(_database!.syncTaskRecords)..where(
            (row) =>
                row.ownerScopeType.equals(ownerScope.scopeTypeValue) &
                row.ownerScopeId.equals(ownerScope.id) &
                row.entityType.equals(purchasedAssetEntityType) &
                row.entityLocalId.equals(productId) &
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
              entityType: purchasedAssetEntityType,
              entityLocalId: productId,
              operation: operation.name,
              status: SyncTaskStatus.pending.name,
              idempotencyKey: ownerScope.idempotencyKey(
                entityType: purchasedAssetEntityType,
                localId: productId,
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
