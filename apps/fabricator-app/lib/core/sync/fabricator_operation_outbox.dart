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

  @visibleForTesting
  FabricatorOperationOutbox.testing({
    required String boxName,
    required Future<Directory> Function() supportDirectory,
    Future<void> Function(PendingFabricatorOperation)? cleanupAssets,
  }) : _name = boxName,
       _supportDirectory = supportDirectory,
       _cleanupAssets = cleanupAssets;

  static final instance = FabricatorOperationOutbox._();
  static const _boxName = 'pending_fabricator_operations_v1';
  String _name = _boxName;
  Future<Directory> Function() _supportDirectory =
      getApplicationSupportDirectory;
  Future<void>? _initializing;
  Future<void> Function(PendingFabricatorOperation)? _cleanupAssets;
  final Map<String, Future<void>> _inFlight = {};
  final Set<String> _discarding = {};
  final Map<String, bool Function(PendingFabricatorOperation)> _eligibility =
      {};

  final ValueNotifier<List<PendingFabricatorOperation>> operations =
      ValueNotifier(const []);
  final Map<String, FabricatorOperationHandler> _handlers = {};
  final Map<String, Timer> _retryTimers = {};
  Box<dynamic>? _box;
  bool _processing = false;
  bool _processAgain = false;

  Future<void> initialize() async {
    await (_initializing ??= _open());
  }

  Future<void> _open() async {
    _box = await Hive.openBox<dynamic>(_name);
    _publish();
  }

  void registerHandler(
    String type,
    FabricatorOperationHandler handler, {
    bool Function(PendingFabricatorOperation)? canRun,
  }) {
    _handlers[type] = handler;
    if (canRun != null) _eligibility[type] = canRun;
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
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(operationId)) {
      throw ArgumentError.value(operationId, 'operationId');
    }
    final root = await _supportDirectory();
    final directory = Directory(
      '${root.path}/pending_fabricator_operations/$operationId',
    );
    for (final path in sourcePaths) {
      if (!await File(path).exists() || await File(path).length() == 0) {
        throw StateError(
          'A selected asset is missing or empty. Select it again.',
        );
      }
    }
    final temporary = Directory(
      '${directory.path}.staging_${DateTime.now().microsecondsSinceEpoch}',
    );
    await temporary.create(recursive: true);
    final staged = <String>[];
    try {
      for (var index = 0; index < sourcePaths.length; index += 1) {
        final source = File(sourcePaths[index]);
        if (!await source.exists()) {
          throw StateError('A selected asset is missing. Select it again.');
        }
        final extension = _extension(source.path);
        final name = 'asset_$index$extension';
        final size = await source.length();
        final copied = await source.copy('${temporary.path}/$name');
        if (size == 0 || await copied.length() != size) {
          throw StateError('The selected asset changed during staging.');
        }
        staged.add('${directory.path}/$name');
      }
      if (await directory.exists()) {
        throw StateError('These assets are already staged.');
      }
      await temporary.rename(directory.path);
    } catch (_) {
      // Only unpublished temporary copies are removed on staging failure.
      if (await temporary.exists()) await temporary.delete(recursive: true);
      rethrow;
    }
    return staged;
  }

  Future<void> enqueue(PendingFabricatorOperation operation) async {
    await initialize();
    if (_read(operation.id) != null) return;
    await _box!.put(operation.id, operation.toJson());
    _publish();
  }

  bool _canRun(PendingFabricatorOperation operation) =>
      _eligibility[operation.type]?.call(operation) ?? true;

  Future<void> runNow(PendingFabricatorOperation operation) {
    if (_discarding.contains(operation.id)) return Future<void>.value();
    final running = _inFlight[operation.id];
    if (running != null) return running;
    final completer = Completer<void>();
    _inFlight[operation.id] = completer.future;
    () async {
      try {
        await _run(operation);
        completer.complete();
      } catch (error, stack) {
        completer.completeError(error, stack);
      } finally {
        _inFlight.remove(operation.id);
      }
    }();
    return completer.future;
  }

  Future<void> _run(PendingFabricatorOperation requested) async {
    await initialize();
    final operation = _read(requested.id);
    if (operation == null || !_canRun(operation)) return;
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
            _canRun(operation) &&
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
    final matching = _readAll().where(
      (operation) =>
          operation.type == type &&
          _canRun(operation) &&
          !_inFlight.containsKey(operation.id) &&
          !_discarding.contains(operation.id),
    );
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
      'traceId': FabricatorLogger.traceId('pending-sync'),
      'attempts': attempts,
      'errorCode': errorCode,
    });
  }

  Future<void> complete(String operationId) async {
    _retryTimers.remove(operationId)?.cancel();
    final operation = _read(operationId);
    if (operation != null) {
      await _cleanupAssets?.call(operation);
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

  Future<void> discard(String operationId) async {
    await initialize();
    if (_inFlight.containsKey(operationId)) {
      throw StateError('Wait for the current upload before discarding.');
    }
    if (!_discarding.add(operationId)) return;
    try {
      await complete(operationId);
    } finally {
      _discarding.remove(operationId);
    }
  }

  @visibleForTesting
  Future<void> close() async {
    await Future.wait(_inFlight.values.map((f) => f.catchError((_) {})));
    for (final timer in _retryTimers.values) {
      timer.cancel();
    }
    await _box?.close();
    operations.dispose();
  }

  Future<void> _set(PendingFabricatorOperation operation) async {
    await initialize();
    if (_read(operation.id) == null || _discarding.contains(operation.id)) {
      return;
    }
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
    if (!_canRun(operation)) return;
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
    return RegExp(r'^\.[a-z0-9]{1,7}$').hasMatch(extension) ? extension : '';
  }
}
