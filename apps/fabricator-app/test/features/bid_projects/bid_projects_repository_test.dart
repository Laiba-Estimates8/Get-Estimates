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

    test('reads the homeowner Windows marketplace payload shape', () {
      final payload = <String, dynamic>{
        'materialType': 'Aluminum',
        'windowNames': <String>['Bedroom', 'Kitchen'],
        'windowEstimates': <Map<String, dynamic>>[
          <String, dynamic>{'width': '6 ft', 'height': '5 ft'},
          <String, dynamic>{'width': '4 ft', 'height': '3 ft'},
        ],
      };

      expect(fabricatorWindowsLine('windows', payload), '2 windows');
      expect(fabricatorWindowSizeLine(payload), '6 ft × 5 ft + 1 more');
      expect(fabricatorWindowPayloadTags(payload), <String>['Aluminum']);
    });

    test('reads area-based and wardrobe marketplace payload shapes', () {
      final gate = <String, dynamic>{
        'flowLabel': 'Main Gate',
        'lengthText': '12 ft',
        'heightText': '7 ft',
        'pillarOption': 'With MS Pillar',
        'automaticGate': true,
      };
      expect(fabricatorWindowsLine('main_gate', gate), 'Main Gate');
      expect(fabricatorWindowSizeLine(gate), '12 ft × 7 ft');
      expect(fabricatorWindowPayloadTags(gate), <String>[
        'With MS Pillar',
        'Automatic Gate',
      ]);

      final panels = <String, dynamic>{
        'flowLabel': 'Wardrobe Panels',
        'lengthText': '3 ft',
        'heightText': '7 ft',
        'panelCount': 3,
      };
      expect(
        fabricatorWindowsLine('wardrobe_panels_aluminum', panels),
        '3 panels',
      );
      expect(fabricatorWindowSizeLine(panels), '3 ft × 7 ft');
    });
  });
}
