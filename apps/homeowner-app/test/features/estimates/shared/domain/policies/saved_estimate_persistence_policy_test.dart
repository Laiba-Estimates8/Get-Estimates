import 'package:app/features/estimates/shared/domain/policies/saved_estimate_persistence_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SavedEstimatePersistencePolicy', () {
    test('board marker in payload always keeps estimate local', () {
      expect(
        SavedEstimatePersistencePolicy.shouldSyncToCloud(
          isSignedInUser: true,
          designId: 'estimate-1',
          detailPayload: const {'boardEstimateMode': true},
        ),
        isFalse,
      );
    });

    test('board id prefix always keeps estimate local', () {
      expect(
        SavedEstimatePersistencePolicy.shouldSyncToCloud(
          isSignedInUser: true,
          designId: 'board-estimate-main-gate-1',
        ),
        isFalse,
      );
    });

    test('signed-in regular estimate is eligible for cloud sync', () {
      expect(
        SavedEstimatePersistencePolicy.shouldSyncToCloud(
          isSignedInUser: true,
          designId: 'estimate-1',
          detailPayload: const {'boardEstimateMode': false},
        ),
        isTrue,
      );
    });

    test('guest estimate remains local', () {
      expect(
        SavedEstimatePersistencePolicy.shouldSyncToCloud(
          isSignedInUser: false,
          designId: 'estimate-1',
        ),
        isFalse,
      );
    });
  });
}
