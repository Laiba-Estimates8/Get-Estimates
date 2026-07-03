import 'package:app/features/notifications/domain/entities/fabricator_notification_item.dart';

enum NotificationsAvailability { requiresSignIn, available }

class NotificationsSnapshot {
  const NotificationsSnapshot({
    required this.availability,
    required this.currentUserId,
    required this.items,
  });

  const NotificationsSnapshot.requiresSignIn()
    : availability = NotificationsAvailability.requiresSignIn,
      currentUserId = '',
      items = const [];

  final NotificationsAvailability availability;
  final String currentUserId;
  final List<FabricatorNotificationItem> items;

  bool get hasUnread => items.any((item) => !item.isRead);
}
