import 'package:app/core/fabricator/fabricator_account_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildFabricatorUserStatusFields', () {
    test('prefers rejected verification records over stale user status', () {
      final result = buildFabricatorUserStatusFields(
        userData: <String, dynamic>{
          'role': 'homeOwner',
          'roles': const <String>['homeOwner', 'fabricator'],
          'accountStatus': 'verification_required',
          'verificationStatus': 'not_submitted',
        },
        fabricatorData: <String, dynamic>{'kycStatus': 'Rejected'},
        verificationData: <String, dynamic>{
          'status': 'rejected',
          'verificationStatus': 'rejected',
        },
      );

      expect(result, const <String, String>{
        'accountStatus': 'verification_rejected',
        'verificationStatus': 'rejected',
      });
    });

    test(
      'keeps pending when verification submission is still under review',
      () {
        final result = buildFabricatorUserStatusFields(
          userData: <String, dynamic>{
            'role': 'fabricator',
            'verificationStatus': 'not_submitted',
          },
          verificationData: <String, dynamic>{'status': 'pending'},
        );

        expect(result, const <String, String>{
          'accountStatus': 'verification_pending',
          'verificationStatus': 'pending',
        });
      },
    );

    test('marks verification required when no approval state exists', () {
      final result = buildFabricatorUserStatusFields(
        userData: <String, dynamic>{
          'role': 'fabricator',
          'verificationStatus': 'not_submitted',
        },
      );

      expect(result, const <String, String>{
        'accountStatus': 'verification_required',
        'verificationStatus': 'not_submitted',
      });
    });
  });

  group('fabricator access helpers', () {
    test('treat rejected fabricator records as rejected access', () {
      final userData = <String, dynamic>{
        'role': 'homeOwner',
        'roles': const <String>['homeOwner', 'fabricator'],
        'accountStatus': 'verification_required',
        'verificationStatus': 'not_submitted',
      };

      expect(
        isFabricatorRejectedUserRecords(
          userData: userData,
          fabricatorData: <String, dynamic>{'kycStatus': 'Rejected'},
          verificationData: <String, dynamic>{'status': 'rejected'},
        ),
        isTrue,
      );
      expect(
        isFabricatorVerificationRequiredUserRecords(
          userData: userData,
          fabricatorData: <String, dynamic>{'kycStatus': 'Rejected'},
          verificationData: <String, dynamic>{'status': 'rejected'},
        ),
        isFalse,
      );
    });
  });
}
