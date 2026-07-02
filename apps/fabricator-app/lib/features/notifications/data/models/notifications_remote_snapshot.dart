import 'package:app/features/notifications/data/models/fabricator_notification_remote_model.dart';

class NotificationsRemoteSnapshot {
  const NotificationsRemoteSnapshot({
    required this.currentUserId,
    required this.items,
  });

  final String currentUserId;
  final List<FabricatorNotificationRemoteModel> items;
}
