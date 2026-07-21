import 'package:app/core/sync/pending_fabricator_operation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('round-trips persisted pending operation state', () {
    final nextRetryAt = DateTime.utc(2026, 7, 20, 12, 30);
    final operation = PendingFabricatorOperation(
      id: 'bid-operation-1',
      type: 'bid_submission',
      payload: const <String, dynamic>{
        'projectId': 'project-1',
        'amount': 125000,
      },
      stagedAssetPaths: const <String>['/staged/proof.jpg'],
      attempts: 3,
      nextRetryAt: nextRetryAt,
      state: PendingFabricatorOperationState.failed,
      safeErrorCode: 'unavailable',
    );

    final restored = PendingFabricatorOperation.fromJson(operation.toJson());

    expect(restored.id, operation.id);
    expect(restored.type, operation.type);
    expect(restored.payload, operation.payload);
    expect(restored.stagedAssetPaths, operation.stagedAssetPaths);
    expect(restored.attempts, 3);
    expect(restored.nextRetryAt, nextRetryAt);
    expect(restored.state, PendingFabricatorOperationState.failed);
    expect(restored.safeErrorCode, 'unavailable');
  });

  test('uses safe pending defaults for older persisted records', () {
    final restored = PendingFabricatorOperation.fromJson(<String, dynamic>{
      'id': 'legacy-operation',
      'type': 'past_project_publish',
      'payload': const <String, dynamic>{},
    });

    expect(restored.state, PendingFabricatorOperationState.pending);
    expect(restored.attempts, 0);
    expect(restored.stagedAssetPaths, isEmpty);
  });
}
