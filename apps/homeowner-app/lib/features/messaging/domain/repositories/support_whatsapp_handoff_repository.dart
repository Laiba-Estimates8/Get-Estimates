abstract class SupportWhatsAppHandoffRepository {
  Future<void> shareAiExchange({
    required String homeownerId,
    required String userMessage,
    required String assistantMessage,
  });

  Future<void> open({
    required String? homeownerId,
    required String customerName,
  });
}
