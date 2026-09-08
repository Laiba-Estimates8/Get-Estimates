class ConversationMessage {
  const ConversationMessage({
    required this.id,
    required this.senderId,
    required this.text,
    this.createdAt,
    this.imageBase64 = '',
    this.product,
    this.pending = false,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime? createdAt;
  final String imageBase64;
  final Map<String, dynamic>? product;
  final bool pending;
}

class ConversationState {
  ConversationState({
    List<ConversationMessage> messages = const [],
    this.loading = false,
    this.loadingEarlier = false,
    this.hasEarlier = false,
    this.error,
    this.peerReadAt,
  }) : messages = List.unmodifiable(messages);

  final List<ConversationMessage> messages;
  final bool loading;
  final bool loadingEarlier;
  final bool hasEarlier;
  final Object? error;
  final DateTime? peerReadAt;
}

abstract interface class ConversationRepository {
  String get ownerId;
  Stream<ConversationState> watch();
  Future<void> loadEarlier();
  Future<void> send({required String text, String? imageBase64});
  Future<bool> markRead(DateTime seenAt);
  Future<void> dispose();
}

class ConversationActions {
  const ConversationActions(this.repository);
  final ConversationRepository repository;
  Stream<ConversationState> watch() => repository.watch();
  Future<void> loadEarlier() => repository.loadEarlier();
  Future<bool> markRead(DateTime seenAt) => repository.markRead(seenAt);
  Future<void> send({required String text, String? imageBase64}) {
    if (text.trim().isEmpty || text.length > 16000) {
      throw ArgumentError('Message must contain 1 to 16000 characters.');
    }
    if (imageBase64 != null &&
        (imageBase64.length <= 20 || imageBase64.length > 800000)) {
      throw ArgumentError('Photo is too large or invalid.');
    }
    return repository.send(text: text.trim(), imageBase64: imageBase64);
  }
}
