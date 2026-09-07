import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/services/notification_service.dart';

/// Start notification listeners independently of visiting the inbox.
Future<void> initializeHomeownerNotifications() async {
  try {
    await NotificationService.instance.initialize(requestPermissions: true);
  } catch (error, stackTrace) {
    HomeownerLogger.error(
      'notification_startup_failed',
      {
        'feature': 'notifications',
        'route': 'startup',
        'errorType': error.runtimeType.toString(),
      },
      error: error,
      stackTrace: stackTrace,
    );
  }
}
