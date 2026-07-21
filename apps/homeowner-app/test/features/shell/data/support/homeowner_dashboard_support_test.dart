import 'package:app/features/shell/data/support/homeowner_dashboard_support.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('verified fabricator visibility', () {
    test('accepts the canonical approved public-profile projection', () {
      expect(
        HomeownerDashboardSupport.isVerifiedFabricatorProfile(const {
          'publicProfileEnabled': true,
        }),
        isTrue,
      );
    });

    test('respects an explicit private profile flag', () {
      expect(
        HomeownerDashboardSupport.isVerifiedFabricatorProfile(const {
          'publicProfileEnabled': false,
          'verificationStatus': 'approved',
        }),
        isFalse,
      );
    });

    test('keeps legacy approved records compatible when flag is absent', () {
      expect(
        HomeownerDashboardSupport.isVerifiedFabricatorProfile(const {
          'verificationStatus': 'approved',
        }),
        isTrue,
      );
    });

    test('rejects profiles without public or legacy approval evidence', () {
      expect(
        HomeownerDashboardSupport.isVerifiedFabricatorProfile(const {
          'verificationStatus': 'pending',
        }),
        isFalse,
      );
    });
  });
}
