import 'package:app/features/notifications/application/notification_destination.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'announcements and legacy payloads open the shared professional inbox',
    () {
      expect(
        notificationDestination({'action': 'announcement'}),
        '/role/fabricator/notifications',
      );
      expect(notificationDestination({}), '/role/fabricator/notifications');
      expect(
        notificationDestination({'route': 'https://example.com'}),
        '/role/fabricator/notifications',
      );
      expect(
        notificationDestination({'route': '/role/fabricator-evil'}),
        '/role/fabricator/notifications',
      );
    },
  );
  test('existing supported project links are retained', () {
    expect(
      notificationDestination({'route': '/role/fabricator/messages'}),
      '/role/fabricator/messages',
    );
    expect(
      notificationDestination({'deepLink': '/public/fabricator/profile'}),
      '/public/fabricator/profile',
    );
  });
}
