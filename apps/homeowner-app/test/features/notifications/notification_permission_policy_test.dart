import 'package:app/features/notifications/domain/notification_permission_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android denied-before-first-prompt still requests permission', () {
    expect(
      shouldRequestNotificationPermission(
        alreadyAllowed: false,
        attemptedThisSession: false,
        isAndroid: true,
        denied: true,
      ),
      isTrue,
    );
  });
  test('respect allowed status, iOS denial, and session prompt limit', () {
    expect(
      shouldRequestNotificationPermission(
        alreadyAllowed: true,
        attemptedThisSession: false,
        isAndroid: true,
        denied: false,
      ),
      isFalse,
    );
    expect(
      shouldRequestNotificationPermission(
        alreadyAllowed: false,
        attemptedThisSession: false,
        isAndroid: false,
        denied: true,
      ),
      isFalse,
    );
    expect(
      shouldRequestNotificationPermission(
        alreadyAllowed: false,
        attemptedThisSession: true,
        isAndroid: true,
        denied: true,
      ),
      isFalse,
    );
    expect(
      shouldRequestNotificationPermission(
        alreadyAllowed: false,
        attemptedThisSession: false,
        isAndroid: false,
        denied: false,
      ),
      isTrue,
    );
  });
}
