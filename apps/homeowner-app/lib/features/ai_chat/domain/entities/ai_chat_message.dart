class AiChatAction {
  const AiChatAction({
    required this.id,
    required this.label,
    required this.type,
    required this.value,
  });

  final String id;
  final String label;
  final String type;
  final String value;
}

class AiChatMessage {
  const AiChatMessage({
    required this.role,
    required this.content,
    this.responseKind = '',
    this.title = '',
    this.subtitle = '',
    this.items = const <String>[],
    this.actions = const <AiChatAction>[],
    this.chatId = '',
    this.ticketId = '',
    this.mode = '',
  });

  final String role;
  final String content;
  final String responseKind;
  final String title;
  final String subtitle;
  final List<String> items;
  final List<AiChatAction> actions;
  final String chatId;
  final String ticketId;
  final String mode;

  AiChatMessage copyWith({String? chatId, String? ticketId}) {
    return AiChatMessage(
      role: role,
      content: content,
      responseKind: responseKind,
      title: title,
      subtitle: subtitle,
      items: items,
      actions: actions,
      chatId: chatId ?? this.chatId,
      ticketId: ticketId ?? this.ticketId,
      mode: mode,
    );
  }
}
