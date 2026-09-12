class FabricatorNotificationRemoteModel {
  const FabricatorNotificationRemoteModel({
    this.navigationData = const {},
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.action,
    required this.storyId,
    required this.ownerId,
    required this.createdAt,
    required this.isRead,
  });

  final String id;
  final Map<String, String> navigationData;
  final String title;
  final String body;
  final String type;
  final String action;
  final String storyId;
  final String ownerId;
  final DateTime? createdAt;
  final bool isRead;
}
