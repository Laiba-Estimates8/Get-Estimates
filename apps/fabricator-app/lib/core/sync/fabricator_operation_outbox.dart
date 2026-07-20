import 'dart:async';
import 'dart:io';

import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/sync/pending_fabricator_operation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

typedef FabricatorOperationHandler =
    Future<void> Function(PendingFabricatorOperation operation);

class FabricatorOperationOutbox {
  FabricatorOperationOutbox._();

  static final instance = FabricatorOperationOutbox._();
  static const _boxName = 'pending_fabricator_operations_v1';

  final ValueNotifier<List<PendingFabricatorOperation>> operations =
      ValueNotifier(const []);
  final Map<String, FabricatorOperationHandler> _handlers = {};
  final Map<String, Timer> _retryTimers = {};
  Box<dynamic>? _box;
  bool _processing = false;
  bool _processAgain = false;

  Future<void> initialize() async {
    _box ??= await Hive.openBox<dynamic>(_boxName);
    _publish();
  }

  void registerHandler(String type, FabricatorOperationHandler handler) {
    _handlers[type] = handler;
    unawaited(processDue(type: type));
    for (final operation in _readAll().where((item) => item.type == type)) {
      _scheduleRetry(operation);
    }
  }

  String newOperationId(String type, String uid) {
    final safeType = type.replaceAll(RegExp('[^a-zA-Z0-9_-]'), '');
    final suffix = uid.length <= 8 ? uid : uid.substring(uid.length - 8);
    return '${safeType}_${DateTime.now().microsecondsSinceEpoch}_$suffix';
  }

  Future<List<String>> stageAssets({
    required String operationId,
    required List<String> sourcePaths,
  }) async {
    if (sourcePaths.isEmpty) return const [];
    final root = await getApplicationSupportDirectory();
    final directory = Directory(
      '${root.path}/pending_fabricator_operations/$operationId',
    );
    await directory.create(recursive: true);
    final staged = <String>[];
    for (var index = 0; index < sourcePaths.length; index += 1) {
      final source = File(sourcePaths[index]);
      if (!await source.exists()) continue;
      final extension = _extension(source.path);
      final target = '${directory.path}/asset_$index$extension';
      await source.copy(target);
      staged.add(target);
    }
    return staged;
  }

  Future<void> enqueue(PendingFabricatorOperation operation) async {
    await initialize();
    await _box!.put(operation.id, operation.toJson());
    _publish();
  }

  Future<void> runNow(PendingFabricatorOperation operation) async {
    final handler = _handlers[operation.type];
    if (handler == null) return;
    await _set(
      operation.copyWith(state: PendingFabricatorOperationState.syncing),
    );
    try {
      await handler(operation);
      await complete(operation.id);
    } catch (error) {
      await fail(operation, error);
      throw PendingFabricatorOperationException(operation.id);
    }
  }

  Future<void> processDue({String? type}) async {
    await initialize();
    if (_processing) {
      _processAgain = true;
      return;
    }
    _processing = true;
    try {
      final now = DateTime.now();
      final due = _readAll().where(
        (operation) =>
            (type == null || operation.type == type) &&
            !operation.nextRetryAt.isAfter(now) &&
            _handlers.containsKey(operation.type),
      );
      for (final operation in due) {
        try {
          await runNow(operation);
        } on PendingFabricatorOperationException {
          // The failed state and next retry time are persisted by runNow.
        }
      }
    } finally {
      _processing = false;
      if (_processAgain) {
        _processAgain = false;
        unawaited(processDue());
      }
    }
  }

  Future<void> retryNow(String type) async {
    await initialize();
    final matching = _readAll().where((operation) => operation.type == type);
    for (final operation in matching) {
      await _set(
        operation.copyWith(
          state: PendingFabricatorOperationState.pending,
          nextRetryAt: DateTime.now(),
        ),
      );
    }
    await processDue(type: type);
  }

  Future<void> fail(PendingFabricatorOperation operation, Object error) async {
    final attempts = operation.attempts + 1;
    final delayMinutes = 1 << (attempts - 1).clamp(0, 6).toInt();
    final errorCode = error is FirebaseException
        ? error.code
        : error.runtimeType.toString();
    final failedOperation = operation.copyWith(
      attempts: attempts,
      state: PendingFabricatorOperationState.failed,
      nextRetryAt: DateTime.now().add(Duration(minutes: delayMinutes)),
      safeErrorCode: errorCode,
    );
    await _set(failedOperation);
    _scheduleRetry(failedOperation);
    FabricatorLogger.warning('operation_pending_sync', {
      'feature': 'offline_sync',
      'operationType': operation.type,
      'operationId': operation.id,
      'attempts': attempts,
      'errorCode': errorCode,
    });
  }

  Future<void> complete(String operationId) async {
    _retryTimers.remove(operationId)?.cancel();
    final operation = _read(operationId);
    if (operation != null) {
      for (final path in operation.stagedAssetPaths) {
        final file = File(path);
        if (await file.exists()) await file.delete();
      }
      final directory = operation.stagedAssetPaths.isEmpty
          ? null
          : File(operation.stagedAssetPaths.first).parent;
      if (directory != null && await directory.exists()) {
        await directory.delete(recursive: true);
      }
    }
    await _box?.delete(operationId);
    _publish();
  }

  Future<void> _set(PendingFabricatorOperation operation) async {
    await initialize();
    await _box!.put(operation.id, operation.toJson());
    _publish();
  }

  PendingFabricatorOperation? _read(String id) {
    final raw = _box?.get(id);
    return raw is Map ? PendingFabricatorOperation.fromJson(raw) : null;
  }

  List<PendingFabricatorOperation> _readAll() {
    return (_box?.values ?? const <dynamic>[])
        .whereType<Map>()
        .map(PendingFabricatorOperation.fromJson)
        .toList(growable: false);
  }

  void _publish() {
    operations.value = List.unmodifiable(_readAll());
  }

  void _scheduleRetry(PendingFabricatorOperation operation) {
    if (!_handlers.containsKey(operation.type)) return;
    _retryTimers.remove(operation.id)?.cancel();
    final delay = operation.nextRetryAt.difference(DateTime.now());
    _retryTimers[operation.id] = Timer(
      delay.isNegative ? Duration.zero : delay,
      () => unawaited(processDue(type: operation.type)),
    );
  }

  static String _extension(String path) {
    final index = path.lastIndexOf('.');
    if (index < 0) return '';
    final extension = path.substring(index).toLowerCase();
    return extension.length <= 8 ? extension : '';
  }
}
