class SupportChatMessageRemoteModel {
  const SupportChatMessageRemoteModel({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime? createdAt;
}
