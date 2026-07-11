import 'dart:math';

import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/core/sync/models/sync_task.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:app/shared/models/sync_operation.dart';
import 'package:app/shared/models/sync_task_status.dart';
import 'package:drift/drift.dart';

abstract class SyncQueue {
  Future<SyncTask> enqueue(SyncTask task);

  Future<List<SyncTask>> listRunnableTasks({
    required DateTime now,
    int limit = 20,
  });

  Future<void> markRunning(String taskId);

  Future<void> markCompleted(String taskId);

  Future<void> markRetry({
    required String taskId,
    required DateTime nextRetryAt,
    required String? errorCode,
    required String? errorMessage,
  });

  Future<void> markBlocked({
    required String taskId,
    required String? errorCode,
    required String? errorMessage,
  });

  Future<void> markCancelled({
    required String taskId,
    required String? errorCode,
    required String? errorMessage,
  });
}

class DriftSyncQueue implements SyncQueue {
  DriftSyncQueue(this._database);

  final AppDatabase _database;

  Future<SyncTask> enqueueMutation({
    required HomeownerOwnerScope ownerScope,
    required String entityType,
    required String entityLocalId,
    required SyncOperation operation,
    String? remoteId,
    String? payloadJson,
    String? dependencyKey,
    String? idempotencyKey,
  }) {
    final now = DateTime.now();
    final task = SyncTask(
      id: _generateTaskId(),
      ownerScope: ownerScope,
      entityType: entityType,
      entityLocalId: entityLocalId,
      remoteId: remoteId,
      operation: operation,
      status: SyncTaskStatus.pending,
      payloadJson: payloadJson,
      idempotencyKey:
          idempotencyKey ??
          ownerScope.idempotencyKey(
            entityType: entityType,
            localId: entityLocalId,
          ),
      dependencyKey: dependencyKey,
      createdAt: now,
      updatedAt: now,
    );
    return enqueue(task);
  }

  @override
  Future<SyncTask> enqueue(SyncTask task) async {
    await _database.into(_database.syncTaskRecords).insert(
          SyncTaskRecordsCompanion.insert(
            id: task.id,
            ownerScopeType: task.ownerScope.scopeTypeValue,
            ownerScopeId: task.ownerScope.id,
            entityType: task.entityType,
            entityLocalId: task.entityLocalId,
            operation: task.operation.name,
            status: task.status.name,
            idempotencyKey: task.idempotencyKey,
            createdAt: task.createdAt,
            updatedAt: task.updatedAt,
            remoteId: Value(task.remoteId),
            payloadJson: Value(task.payloadJson),
            retryCount: Value(task.retryCount),
            nextRetryAt: Value(task.nextRetryAt),
            dependencyKey: Value(task.dependencyKey),
            lastErrorCode: Value(task.lastErrorCode),
            lastErrorMessage: Value(task.lastErrorMessage),
          ),
        );
    return task;
  }

  @override
  Future<List<SyncTask>> listRunnableTasks({
    required DateTime now,
    int limit = 20,
  }) async {
    final query = _database.select(_database.syncTaskRecords)
      ..where(
        (row) =>
            row.status.equals(SyncTaskStatus.pending.name) &
            (row.nextRetryAt.isNull() | row.nextRetryAt.isSmallerOrEqualValue(now)),
      )
      ..orderBy([
        (row) => OrderingTerm.asc(row.createdAt),
      ])
      ..limit(limit);

    final records = await query.get();
    return records.map(SyncTask.fromRecord).toList(growable: false);
  }

  @override
  Future<void> markRunning(String taskId) {
    return (_database.update(_database.syncTaskRecords)
          ..where((row) => row.id.equals(taskId)))
        .write(
      SyncTaskRecordsCompanion(
        status: Value(SyncTaskStatus.running.name),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> markCompleted(String taskId) {
    return (_database.update(_database.syncTaskRecords)
          ..where((row) => row.id.equals(taskId)))
        .write(
      SyncTaskRecordsCompanion(
        status: Value(SyncTaskStatus.completed.name),
        updatedAt: Value(DateTime.now()),
        lastErrorCode: const Value(null),
        lastErrorMessage: const Value(null),
      ),
    );
  }

  @override
  Future<void> markRetry({
    required String taskId,
    required DateTime nextRetryAt,
    required String? errorCode,
    required String? errorMessage,
  }) async {
    final record = await (_database.select(_database.syncTaskRecords)
          ..where((row) => row.id.equals(taskId)))
        .getSingle();

    await (_database.update(_database.syncTaskRecords)
          ..where((row) => row.id.equals(taskId)))
        .write(
      SyncTaskRecordsCompanion(
        status: Value(SyncTaskStatus.pending.name),
        retryCount: Value(record.retryCount + 1),
        nextRetryAt: Value(nextRetryAt),
        updatedAt: Value(DateTime.now()),
        lastErrorCode: Value(errorCode),
        lastErrorMessage: Value(errorMessage),
      ),
    );
  }

  @override
  Future<void> markBlocked({
    required String taskId,
    required String? errorCode,
    required String? errorMessage,
  }) {
    return (_database.update(_database.syncTaskRecords)
          ..where((row) => row.id.equals(taskId)))
        .write(
      SyncTaskRecordsCompanion(
        status: Value(SyncTaskStatus.blocked.name),
        updatedAt: Value(DateTime.now()),
        lastErrorCode: Value(errorCode),
        lastErrorMessage: Value(errorMessage),
      ),
    );
  }

  @override
  Future<void> markCancelled({
    required String taskId,
    required String? errorCode,
    required String? errorMessage,
  }) {
    return (_database.update(_database.syncTaskRecords)
          ..where((row) => row.id.equals(taskId)))
        .write(
      SyncTaskRecordsCompanion(
        status: Value(SyncTaskStatus.cancelled.name),
        updatedAt: Value(DateTime.now()),
        lastErrorCode: Value(errorCode),
        lastErrorMessage: Value(errorMessage),
      ),
    );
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
