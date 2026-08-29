import 'package:app/features/ai_chat/domain/entities/ai_chat_message.dart';
import 'package:app/features/ai_chat/domain/repositories/ai_chat_repository.dart';

class SendAiChatMessageUseCase {
  SendAiChatMessageUseCase(this._repository);

  final AiChatRepository _repository;

  Future<AiChatMessage> call({
    required List<AiChatMessage> history,
    required String userMessage,
  }) {
    return _repository.sendMessage(history: history, userMessage: userMessage);
  }
}
