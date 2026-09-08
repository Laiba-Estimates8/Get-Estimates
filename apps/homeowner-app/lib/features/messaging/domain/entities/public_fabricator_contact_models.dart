class PublicFabricatorContactMessage {
  const PublicFabricatorContactMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
    required this.messageType,
    required this.imageBase64,
    this.product,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime? createdAt;
  final String messageType;
  final String imageBase64;
  final Map<String, dynamic>? product;
}

class PublicFabricatorContactThreadView {
  const PublicFabricatorContactThreadView({
    required this.threadId,
    required this.homeownerId,
    required this.fabricatorId,
    required this.fabricatorName,
    required this.companyName,
    required this.avatarUrl,
    required this.homeownerCanSend,
    required this.fabricatorReplyEnabled,
    required this.subscriptionPublicStatus,
    required this.subscriptionPlanLabel,
    required this.subscriptionContactAdminRequired,
    required this.messages,
  });

  final String threadId;
  final String homeownerId;
  final String fabricatorId;
  final String fabricatorName;
  final String companyName;
  final String avatarUrl;
  final bool homeownerCanSend;
  final bool fabricatorReplyEnabled;
  final String subscriptionPublicStatus;
  final String subscriptionPlanLabel;
  final bool subscriptionContactAdminRequired;
  final List<PublicFabricatorContactMessage> messages;
}
