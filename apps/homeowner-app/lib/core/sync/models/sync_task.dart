import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:app/shared/models/sync_operation.dart';
import 'package:app/shared/models/sync_task_status.dart';

class SyncTask {
  const SyncTask({
    required this.id,
    required this.ownerScope,
    required this.entityType,
    required this.entityLocalId,
    required this.operation,
    required this.status,
    required this.idempotencyKey,
    required this.createdAt,
    required this.updatedAt,
    this.remoteId,
    this.payloadJson,
    this.retryCount = 0,
    this.nextRetryAt,
    this.dependencyKey,
    this.lastErrorCode,
    this.lastErrorMessage,
  });

  final String id;
  final HomeownerOwnerScope ownerScope;
  final String entityType;
  final String entityLocalId;
  final String? remoteId;
  final SyncOperation operation;
  final SyncTaskStatus status;
  final String? payloadJson;
  final String idempotencyKey;
  final int retryCount;
  final DateTime? nextRetryAt;
  final String? dependencyKey;
  final String? lastErrorCode;
  final String? lastErrorMessage;
  final DateTime createdAt;
  final DateTime updatedAt;

  SyncTask copyWith({
    String? id,
    HomeownerOwnerScope? ownerScope,
    String? entityType,
    String? entityLocalId,
    String? remoteId,
    SyncOperation? operation,
    SyncTaskStatus? status,
    String? payloadJson,
    String? idempotencyKey,
    int? retryCount,
    DateTime? nextRetryAt,
    String? dependencyKey,
    String? lastErrorCode,
    String? lastErrorMessage,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SyncTask(
      id: id ?? this.id,
      ownerScope: ownerScope ?? this.ownerScope,
      entityType: entityType ?? this.entityType,
      entityLocalId: entityLocalId ?? this.entityLocalId,
      remoteId: remoteId ?? this.remoteId,
      operation: operation ?? this.operation,
      status: status ?? this.status,
      payloadJson: payloadJson ?? this.payloadJson,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      retryCount: retryCount ?? this.retryCount,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      dependencyKey: dependencyKey ?? this.dependencyKey,
      lastErrorCode: lastErrorCode ?? this.lastErrorCode,
      lastErrorMessage: lastErrorMessage ?? this.lastErrorMessage,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory SyncTask.fromRecord(SyncTaskRecord record) {
    return SyncTask(
      id: record.id,
      ownerScope: HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.values.byName(record.ownerScopeType),
        id: record.ownerScopeId,
      ),
      entityType: record.entityType,
      entityLocalId: record.entityLocalId,
      remoteId: record.remoteId,
      operation: SyncOperation.values.byName(record.operation),
      status: SyncTaskStatus.values.byName(record.status),
      payloadJson: record.payloadJson,
      idempotencyKey: record.idempotencyKey,
      retryCount: record.retryCount,
      nextRetryAt: record.nextRetryAt,
      dependencyKey: record.dependencyKey,
      lastErrorCode: record.lastErrorCode,
      lastErrorMessage: record.lastErrorMessage,
      createdAt: record.createdAt,
      updatedAt: record.updatedAt,
    );
  }
}
