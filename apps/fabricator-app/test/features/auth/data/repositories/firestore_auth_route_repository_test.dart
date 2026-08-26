import 'package:app/features/auth/data/repositories/firestore_auth_route_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveArchitectVerificationStatus', () {
    test('treats an approved verification record as approved', () {
      expect(
        resolveArchitectVerificationStatus(
          verificationData: const {'status': 'approved'},
          userData: const {
            'verificationStatus': 'pending',
            'architectWorkspace': {'profileComplete': false},
          },
        ),
        'approved',
      );
    });

    test('supports verificationStatus used by approval reviewers', () {
      expect(
        resolveArchitectVerificationStatus(
          verificationData: const {'verificationStatus': 'APPROVED'},
        ),
        'approved',
      );
    });

    test('falls back to the shared user record for legacy approvals', () {
      expect(
        resolveArchitectVerificationStatus(
          userData: const {'accountStatus': 'approved'},
        ),
        'approved',
      );
    });

    test('keeps pending and rejected routing distinct', () {
      expect(
        resolveArchitectVerificationStatus(
          verificationData: const {'status': 'pending'},
        ),
        'pending',
      );
      expect(
        resolveArchitectVerificationStatus(
          verificationData: const {'status': 'rejected'},
        ),
        'rejected',
      );
    });
  });
}
