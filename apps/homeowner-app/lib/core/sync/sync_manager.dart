import 'package:app/core/sync/sync_backoff_policy.dart';
import 'package:app/core/sync/sync_handler.dart';
import 'package:app/core/sync/sync_handler_registry.dart';
import 'package:app/core/sync/sync_queue.dart';

class SyncManager {
  SyncManager({
    required this._queue,
    required this._handlerRegistry,
    required this._backoffPolicy,
  });

  final SyncQueue _queue;
  final SyncHandlerRegistry _handlerRegistry;
  final SyncBackoffPolicy _backoffPolicy;

  bool _isRunning = false;

  Future<void> processPendingTasks({int batchSize = 20}) async {
    if (_isRunning) {
      return;
    }

    _isRunning = true;
    try {
      final tasks = await _queue.listRunnableTasks(
        now: DateTime.now(),
        limit: batchSize,
      );
      for (final task in tasks) {
        final handler = _handlerRegistry.handlerFor(task.entityType);
        if (handler == null) {
          continue;
        }

        await _queue.markRunning(task.id);
        final result = await handler.handle(task);
        await _applyResult(
          taskId: task.id,
          retryCount: task.retryCount,
          result: result,
        );
      }
    } finally {
      _isRunning = false;
    }
  }

  Future<void> _applyResult({
    required String taskId,
    required int retryCount,
    required SyncTaskExecutionResult result,
  }) {
    switch (result.status) {
      case SyncTaskExecutionStatus.success:
        return _queue.markCompleted(taskId);
      case SyncTaskExecutionStatus.retry:
        final nextWindow = _backoffPolicy.nextWindow(retryCount);
        return _queue.markRetry(
          taskId: taskId,
          nextRetryAt: DateTime.now().add(nextWindow.delay),
          errorCode: result.errorCode,
          errorMessage: result.errorMessage,
        );
      case SyncTaskExecutionStatus.blocked:
        return _queue.markBlocked(
          taskId: taskId,
          errorCode: result.errorCode,
          errorMessage: result.errorMessage,
        );
      case SyncTaskExecutionStatus.cancelled:
        return _queue.markCancelled(
          taskId: taskId,
          errorCode: result.errorCode,
          errorMessage: result.errorMessage,
        );
    }
  }
}
