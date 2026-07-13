import 'package:app/core/sync/models/sync_task.dart';

enum SyncTaskExecutionStatus {
  success,
  retry,
  blocked,
  cancelled,
}

class SyncTaskExecutionResult {
  const SyncTaskExecutionResult._({
    required this.status,
    this.errorCode,
    this.errorMessage,
  });

  const SyncTaskExecutionResult.success()
      : this._(status: SyncTaskExecutionStatus.success);

  const SyncTaskExecutionResult.retry({
    String? errorCode,
    String? errorMessage,
  }) : this._(
          status: SyncTaskExecutionStatus.retry,
          errorCode: errorCode,
          errorMessage: errorMessage,
        );

  const SyncTaskExecutionResult.blocked({
    String? errorCode,
    String? errorMessage,
  }) : this._(
          status: SyncTaskExecutionStatus.blocked,
          errorCode: errorCode,
          errorMessage: errorMessage,
        );

  const SyncTaskExecutionResult.cancelled({
    String? errorCode,
    String? errorMessage,
  }) : this._(
          status: SyncTaskExecutionStatus.cancelled,
          errorCode: errorCode,
          errorMessage: errorMessage,
        );

  final SyncTaskExecutionStatus status;
  final String? errorCode;
  final String? errorMessage;
}

abstract class SyncHandler {
  const SyncHandler();

  String get entityType;

  Future<SyncTaskExecutionResult> handle(SyncTask task);
}
