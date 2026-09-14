import 'package:app/features/notifications/data/models/fabricator_notification_remote_model.dart';
import 'package:app/features/notifications/domain/entities/fabricator_notification_item.dart';

extension FabricatorNotificationRemoteModelMapper
    on FabricatorNotificationRemoteModel {
  FabricatorNotificationItem toEntity() {
    return FabricatorNotificationItem(
      navigationData: navigationData,
      id: id,
      title: title,
      body: body,
      type: type,
      action: action,
      storyId: storyId,
      ownerId: ownerId,
      createdAt: createdAt,
      isRead: isRead,
    );
  }
}
