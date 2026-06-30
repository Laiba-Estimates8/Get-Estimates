import 'package:app/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('fabricator bid helpers', () {
    test('detects open bid projects from status and expiry', () {
      final isOpen = isFabricatorBidProjectOpen({
        'status': 'Live',
        'acceptedResponseId': '',
      }, DateTime(2026, 6, 30));

      final isClosed = isFabricatorBidProjectOpen({
        'status': 'Closed',
        'acceptedResponseId': '',
      }, DateTime(2026, 6, 30));

      expect(isOpen, isTrue);
      expect(isClosed, isFalse);
    });

    test('maps homeowner decisions to submitted-bid status', () {
      expect(
        fabricatorBidStatusFromProject(
          project: const <String, dynamic>{'acceptedResponseId': 'vendor-1'},
          responseDocId: 'vendor-1',
          response: const <String, dynamic>{'homeownerDecision': ''},
        ),
        'Accepted',
      );

      expect(
        fabricatorBidStatusFromProject(
          project: const <String, dynamic>{'acceptedResponseId': ''},
          responseDocId: 'vendor-1',
          response: const <String, dynamic>{'homeownerDecision': 'rejected'},
        ),
        'Rejected',
      );

      expect(
        fabricatorBidStatusFromProject(
          project: const <String, dynamic>{'acceptedResponseId': ''},
          responseDocId: 'vendor-1',
          response: const <String, dynamic>{'homeownerDecision': ''},
        ),
        'Pending',
      );
    });
  });
}
