import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:app/shared/models/entity_sync_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  SavedEstimate estimate({
    required String designId,
    Map<String, dynamic> detailPayload = const {},
  }) {
    final now = DateTime(2026, 7, 21);
    return SavedEstimate(
      designId: designId,
      title: 'Estimate',
      detailPayload: detailPayload,
      syncStatus: EntitySyncStatus.synced,
      createdAt: now,
      updatedAt: now,
    );
  }

  group('SavedEstimate.isBuildBoardOnly', () {
    test('recognizes the explicit board estimate marker', () {
      expect(
        estimate(
          designId: 'main-gate-estimate-1',
          detailPayload: const {'boardEstimateMode': true},
        ).isBuildBoardOnly,
        isTrue,
      );
    });

    test(
      'recognizes reserved board ids when legacy payload lost its marker',
      () {
        expect(
          estimate(designId: 'board-estimate-123').isBuildBoardOnly,
          isTrue,
        );
      },
    );

    test('keeps ordinary estimates visible', () {
      expect(
        estimate(designId: 'main-gate-estimate-1').isBuildBoardOnly,
        isFalse,
      );
    });
  });
}
