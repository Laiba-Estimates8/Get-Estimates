import 'package:app/features/messaging/data/repositories/whatsapp_support_handoff_repository.dart';
import 'package:app/features/messaging/domain/repositories/support_whatsapp_handoff_repository.dart';

class ShareSupportAiExchangeUseCase {
  ShareSupportAiExchangeUseCase({SupportWhatsAppHandoffRepository? repository})
    : _repository = repository ?? WhatsappSupportHandoffRepository();

  final SupportWhatsAppHandoffRepository _repository;

  Future<void> call({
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
  }) {
    return _repository.shareAiExchange(
      homeownerId: homeownerId,
      userMessage: userMessage,
      assistantMessage: assistantMessage,
      responseKind: responseKind,
      responseTitle: responseTitle,
      responseSubtitle: responseSubtitle,
      responseItems: responseItems,
      responseActions: responseActions,
      chatId: chatId,
      ticketId: ticketId,
      responseMode: responseMode,
    );
  }
}
