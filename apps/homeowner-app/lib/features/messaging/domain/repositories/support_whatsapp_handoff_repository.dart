abstract class SupportWhatsAppHandoffRepository {
  Future<void> shareAiExchange({
    required String homeownerId,
    required String userMessage,
    required String assistantMessage,
    String responseKind = '',
    String responseTitle = '',
    String responseSubtitle = '',
    List<String> responseItems = const <String>[],
    List<Map<String, String>> responseActions = const <Map<String, String>>[],
    String chatId = '',
    String ticketId = '',
    String responseMode = '',
  });

  Future<void> open({
    required String? homeownerId,
    required String customerName,
    String chatId = '',
    String ticketId = '',
  });
}
