import 'package:app/features/ai_chat/domain/entities/ai_chat_message.dart';

abstract class AiChatRepository {
  Future<String> sendMessage({
    required List<AiChatMessage> history,
    required String userMessage,
  });

  void close();
}
