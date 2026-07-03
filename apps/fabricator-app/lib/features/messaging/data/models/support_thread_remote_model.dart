class SupportThreadRemoteModel {
  const SupportThreadRemoteModel({
    required this.threadId,
    required this.lastMessage,
    required this.updatedAt,
  });

  final String threadId;
  final String lastMessage;
  final DateTime? updatedAt;
}
