import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/features/professional_review/domain/review_account_status.dart';

void main() {
  test('verification decisions preserve independent account restrictions', () {
    for (final status in [
      'suspended',
      'disabled',
      'deleted',
      'pending_deletion',
    ]) {
      for (final next in [
        'approved',
        'verification_pending',
        'verification_rejected',
        'disabled',
      ]) {
        expect(reviewAccountStatus(' $status ', next), status);
      }
    }
  });
  test('verification-only restrictions can be resolved by review', () {
    for (final status in [
      null,
      'pending',
      'verification_rejected',
      'verification_required',
      'approved',
    ]) {
      expect(reviewAccountStatus(status, 'approved'), 'approved');
      expect(
        reviewAccountStatus(status, 'verification_pending'),
        'verification_pending',
      );
    }
  });
}
