import 'package:app/features/ai_chat/data/datasources/ai_chat_history_remote_datasource.dart';
import 'package:app/features/ai_chat/data/services/home_owner_ai_chat_client.dart';
import 'package:app/features/ai_chat/domain/entities/ai_chat_message.dart';
import 'package:app/features/ai_chat/domain/repositories/ai_chat_repository.dart';

class AiChatRepositoryImpl implements AiChatRepository {
  AiChatRepositoryImpl(this._client, {AiChatHistoryRemoteDataSource? history})
    : _history = history ?? AiChatHistoryRemoteDataSource();

  final HomeOwnerAiChatClient _client;
  final AiChatHistoryRemoteDataSource _history;

  @override
  void close() => _client.close();

  @override
  Future<AiChatMessage> sendMessage({
    required List<AiChatMessage> history,
    required String userMessage,
  }) {
    return _client
        .sendRichMessage(
          history: history
              .map(
                (message) => HomeOwnerAiChatMessage(
                  role: message.role,
                  content: message.content,
                ),
              )
              .toList(growable: false),
          userMessage: userMessage,
        )
        .then(
          (reply) => AiChatMessage(
            role: 'assistant',
            content: reply.text,
            responseKind: reply.responseKind,
            title: reply.title,
            subtitle: reply.subtitle,
            items: reply.items,
            actions: reply.actions
                .map(
                  (action) => AiChatAction(
                    id: action.id,
                    label: action.label,
                    type: action.type,
                    value: action.value,
                  ),
                )
                .toList(growable: false),
            chatId: reply.chatId,
            ticketId: reply.ticketId,
            mode: reply.mode,
          ),
        );
  }

  @override
  Future<List<AiChatMessage>> loadHistory({required String userId}) {
    return _history.load(userId);
  }
}
