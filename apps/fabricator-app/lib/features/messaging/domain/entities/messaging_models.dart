enum MessagingAvailability { available, requiresSignIn, forbidden }

enum MessagingThreadType { support, bid, publicLead }

class MessageInboxThread {
  const MessageInboxThread({
    required this.threadId,
    required this.type,
    required this.title,
    required this.sender,
    required this.preview,
    required this.updatedAt,
    required this.unread,
    required this.unreadCount,
    this.bidProjectId,
    this.peerTitle,
    this.publicThreadId,
    this.replyEnabled,
    this.peerUserId,
  });

  final String threadId;
  final MessagingThreadType type;
  final String title;
  final String sender;
  final String preview;
  final DateTime? updatedAt;
  final bool unread;
  final int unreadCount;
  final String? bidProjectId;
  final String? peerTitle;
  final String? publicThreadId;
  final bool? replyEnabled;
  final String? peerUserId;
}

class MessagesInboxSnapshot {
  const MessagesInboxSnapshot({
    required this.availability,
    required this.currentUserId,
    required this.threads,
  });

  final MessagingAvailability availability;
  final String currentUserId;
  final List<MessageInboxThread> threads;
}

class SupportChatMessage {
  const SupportChatMessage({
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

class SupportChatSnapshot {
  const SupportChatSnapshot({
    required this.availability,
    required this.currentUserId,
    required this.title,
    required this.messages,
  });

  final MessagingAvailability availability;
  final String currentUserId;
  final String title;
  final List<SupportChatMessage> messages;
}

class PublicLeadChatMessage {
  const PublicLeadChatMessage({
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

class PublicLeadChatSnapshot {
  const PublicLeadChatSnapshot({
    required this.availability,
    required this.currentUserId,
    required this.threadId,
    required this.peerTitle,
    required this.peerUserId,
    required this.avatarUrl,
    required this.replyEnabled,
    required this.subscriptionStatus,
    required this.messages,
  });

  final MessagingAvailability availability;
  final String currentUserId;
  final String threadId;
  final String peerTitle;
  final String peerUserId;
  final String avatarUrl;
  final bool replyEnabled;
  final String subscriptionStatus;
  final List<PublicLeadChatMessage> messages;
}
