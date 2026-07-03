import 'package:app/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart';
import 'package:app/features/bid_projects/data/models/bid_project_listing_record.dart';
import 'package:app/features/bid_projects/data/mappers/bid_project_listing_mapper.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/policies/bid_project_access_policy.dart';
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

    test('resolves bid chat access for allowed and disallowed roles', () {
      final allowed = resolveBidChatAccess(
        currentUserId: 'vendor-1',
        bidProjectId: 'project-1',
        vendorId: 'vendor-1',
        peerTitle: 'Customer',
        userData: const <String, dynamic>{'role': 'fabricator'},
      );

      final denied = resolveBidChatAccess(
        currentUserId: 'vendor-1',
        bidProjectId: 'project-1',
        vendorId: 'vendor-1',
        peerTitle: 'Customer',
        userData: const <String, dynamic>{'role': 'homeowner'},
      );

      expect(allowed.availability, BidChatAvailability.available);
      expect(denied.availability, BidChatAvailability.forbidden);
    });

    test('maps typed listing records into bid listing entities', () {
      const record = BidProjectListingRecord(
        projectId: 'project-1',
        vendorId: 'vendor-4',
        title: 'Kitchen Windows',
        customerName: 'Customer',
        daysLeftText: '2 days left',
        windowsText: '4 windows',
        sizeText: '120 x 100',
        tags: <String>['windows', 'UPVC'],
        budgetText: 'PKR 450,000',
        customerBudgetPkr: 450000,
        postedAgoText: '3h ago',
      );

      final listing = record.toDomain();

      expect(listing.bidProjectId, 'project-1');
      expect(listing.vendorId, 'vendor-4');
      expect(listing.title, 'Kitchen Windows');
      expect(listing.tags, ['windows', 'UPVC']);
    });
  });
}
