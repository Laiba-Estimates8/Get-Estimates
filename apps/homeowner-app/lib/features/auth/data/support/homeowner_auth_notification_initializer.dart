import 'package:app/core/services/notification_service.dart';

class HomeownerAuthNotificationInitializer {
  const HomeownerAuthNotificationInitializer._();

  static const HomeownerAuthNotificationInitializer instance =
      HomeownerAuthNotificationInitializer._();

  Future<void> initialize() {
    return NotificationService.instance.initialize(requestPermissions: true);
  }
}
