import 'package:app/features/ai_chat/data/services/home_owner_ai_chat_client.dart';
import 'package:app/features/ai_chat/domain/entities/ai_chat_message.dart';
import 'package:app/features/ai_chat/domain/repositories/ai_chat_repository.dart';

class AiChatRepositoryImpl implements AiChatRepository {
  AiChatRepositoryImpl(this._client);

  final HomeOwnerAiChatClient _client;

  @override
  void close() => _client.close();

  @override
  Future<String> sendMessage({
    required List<AiChatMessage> history,
    required String userMessage,
  }) {
    return _client.sendMessage(
      history: history
          .map(
            (message) => HomeOwnerAiChatMessage(
              role: message.role,
              content: message.content,
            ),
          )
          .toList(growable: false),
      userMessage: userMessage,
    );
  }
}
