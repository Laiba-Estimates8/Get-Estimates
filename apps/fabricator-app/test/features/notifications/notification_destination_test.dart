import 'package:app/features/notifications/application/notification_destination.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empty normalized fields do not hide valid fallbacks', () {
    expect(
      notificationDestination({
        'route': '',
        'deepLink': '/role/fabricator/projects',
      }),
      '/role/fabricator/projects',
    );
    expect(
      notificationDestination({'productId': '', 'designId': 'one'}),
      notificationDestination({'productId': 'one'}),
    );
  });
  test(
    'typed alerts route with safe arguments while incomplete payloads stay in the inbox',
    () {
      final payload = {
        'action': 'bid_message',
        'bidProjectId': 'project',
        'vendorId': 'vendor',
      };
      expect(
        notificationDestination(payload),
        '/role/fabricator/projects/bids/chat',
      );
      expect(notificationArguments(payload)['bidProjectId'], 'project');
      expect(
        notificationDestination({'inquiryId': 'inquiry'}),
        '/role/architect',
      );
      expect(
        notificationDestination({
          'route': '/role/fabricator/projects/bids/chat',
        }),
        '/role/fabricator/notifications',
      );
    },
  );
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
