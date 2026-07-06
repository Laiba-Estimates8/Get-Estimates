import 'package:app/features/ai_chat/application/usecases/send_ai_chat_message_usecase.dart';
import 'package:app/features/ai_chat/domain/entities/ai_chat_message.dart';
import 'package:app/features/ai_chat/domain/repositories/ai_chat_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class AiChatState {
  const AiChatState({
    required this.messages,
    this.loading = false,
    this.error = '',
  });

  final List<AiChatMessage> messages;
  final bool loading;
  final String error;

  AiChatState copyWith({
    List<AiChatMessage>? messages,
    bool? loading,
    String? error,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      loading: loading ?? this.loading,
      error: error ?? this.error,
    );
  }
}

class AiChatCubit extends Cubit<AiChatState> {
  AiChatCubit(this._sendMessage, this._repository, {required String welcome})
    : super(
        AiChatState(
          messages: <AiChatMessage>[
            AiChatMessage(role: 'assistant', content: welcome),
          ],
        ),
      );

  final SendAiChatMessageUseCase _sendMessage;
  final AiChatRepository _repository;

  Future<void> submitMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.loading) return;
    final userMessage = AiChatMessage(role: 'user', content: trimmed);
    final nextMessages = [...state.messages, userMessage];
    emit(state.copyWith(messages: nextMessages, loading: true, error: ''));
    try {
      final history = nextMessages
          .where(
            (message) => message.role == 'user' || message.role == 'assistant',
          )
          .toList(growable: false);
      final reply = await _sendMessage(history: history, userMessage: trimmed);
      emit(
        state.copyWith(
          messages: [
            ...nextMessages,
            AiChatMessage(role: 'assistant', content: reply),
          ],
          loading: false,
          error: '',
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          messages: [
            ...nextMessages,
            const AiChatMessage(
              role: 'assistant',
              content:
                  'Sorry, I am having trouble replying right now. Please try again in a moment.',
            ),
          ],
          loading: false,
          error: error.toString().replaceFirst('Bad state: ', ''),
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _repository.close();
    return super.close();
  }
}
