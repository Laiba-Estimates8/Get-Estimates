class HomeownerNotificationItem {
  const HomeownerNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.action,
    required this.createdAt,
    required this.isRead,
    required this.data,
  });

  final String id;
  final String title;
  final String message;
  final String type;
  final String? action;
  final DateTime? createdAt;
  final bool isRead;
  final Map<String, dynamic> data;
}
