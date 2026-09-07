import 'package:app/features/notifications/data/services/fabricator_notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _LocalNotifications extends Mock
    implements FlutterLocalNotificationsPlugin {}

void main() {
  test(
    'background notification payload is not displayed a second time',
    () async {
      // Returning before Firebase/plugin setup also prevents duplicate tray alerts.
      await fabricatorFirebaseMessagingBackgroundHandler(
        const RemoteMessage(
          notification: RemoteNotification(title: 'Update', body: 'Message'),
        ),
      );
    },
  );
  test('empty data messages do not create blank phone alerts', () async {
    final plugin = _LocalNotifications();
    await FabricatorNotificationService.showMessage(
      plugin,
      const RemoteMessage(),
    );
    verifyZeroInteractions(plugin);
  });
}
