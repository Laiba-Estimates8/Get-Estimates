import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/policies/bid_project_access_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveBidChatAccess', () {
    test('requires sign-in when no current user id is available', () {
      final access = resolveBidChatAccess(
        currentUserId: '',
        bidProjectId: 'project-1',
        vendorId: 'vendor-1',
        peerTitle: 'Customer',
      );

      expect(access.availability, BidChatAvailability.requiresSignIn);
      expect(access.peerTitle, 'Chat');
    });

    test('marks route invalid when project or vendor id is missing', () {
      final access = resolveBidChatAccess(
        currentUserId: 'vendor-1',
        bidProjectId: ' ',
        vendorId: '',
        peerTitle: 'Customer',
      );

      expect(access.availability, BidChatAvailability.invalidRoute);
      expect(access.currentUserId, 'vendor-1');
      expect(access.bidProjectId, '');
      expect(access.vendorId, '');
      expect(access.peerTitle, 'Customer');
    });

    test(
      'forbids chat when payload vendor does not match signed-in vendor',
      () {
        final access = resolveBidChatAccess(
          currentUserId: 'vendor-1',
          bidProjectId: 'project-1',
          vendorId: 'vendor-2',
          peerTitle: 'Customer',
          userData: const <String, dynamic>{'role': 'fabricator'},
        );

        expect(access.availability, BidChatAvailability.forbidden);
      },
    );

    test('forbids chat for unsupported roles', () {
      final access = resolveBidChatAccess(
        currentUserId: 'vendor-1',
        bidProjectId: 'project-1',
        vendorId: 'vendor-1',
        peerTitle: 'Customer',
        userData: const <String, dynamic>{'role': 'homeowner'},
      );

      expect(access.availability, BidChatAvailability.forbidden);
    });

    test('allows chat for fabricator roles and preserves fallback title', () {
      final access = resolveBidChatAccess(
        currentUserId: 'vendor-1',
        bidProjectId: 'project-1',
        vendorId: 'vendor-1',
        peerTitle: ' ',
        userData: const <String, dynamic>{'role': 'support'},
      );

      expect(access.availability, BidChatAvailability.available);
      expect(access.peerTitle, 'Chat');
      expect(access.currentUserId, 'vendor-1');
    });
  });
}
