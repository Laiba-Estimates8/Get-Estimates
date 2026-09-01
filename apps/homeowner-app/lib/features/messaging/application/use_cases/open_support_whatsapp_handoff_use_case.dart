import 'package:app/features/messaging/data/repositories/whatsapp_support_handoff_repository.dart';
import 'package:app/features/messaging/domain/repositories/support_whatsapp_handoff_repository.dart';

class OpenSupportWhatsAppHandoffUseCase {
  OpenSupportWhatsAppHandoffUseCase({
    SupportWhatsAppHandoffRepository? repository,
  }) : _repository = repository ?? WhatsappSupportHandoffRepository();

  final SupportWhatsAppHandoffRepository _repository;

  Future<void> call({
    required String? homeownerId,
    required String customerName,
    String chatId = '',
    String ticketId = '',
  }) {
    return _repository.open(
      homeownerId: homeownerId,
      customerName: customerName,
      chatId: chatId,
      ticketId: ticketId,
    );
  }
}
