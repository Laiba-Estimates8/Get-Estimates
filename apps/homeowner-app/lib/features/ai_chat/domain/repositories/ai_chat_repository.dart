import 'package:app/features/ai_chat/domain/entities/ai_chat_message.dart';

abstract class AiChatRepository {
  Future<AiChatMessage> sendMessage({
    required List<AiChatMessage> history,
    required String userMessage,
  });

  Future<List<AiChatMessage>> loadHistory({required String userId});

  void close();
}
