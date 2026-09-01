import 'package:app/features/ai_chat/application/usecases/send_ai_chat_message_usecase.dart';
import 'package:app/features/ai_chat/domain/entities/ai_chat_message.dart';
import 'package:app/features/ai_chat/domain/repositories/ai_chat_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const homeOwnerAiChatWelcomeMessage =
    'Assalam-o-Alaikum, welcome to Get Estimates.\n\n'
    'I’m Esti, your Get Estimates Design Concierge. What are you working on '
    'today — an estimate, '
    'a design, measurements, or something else?\n\n'
    'Tell me the issue you’re facing and I’ll guide you with the next best '
    'step. If you need a human expert, I’ll connect you with our Support Team '
    'on WhatsApp.';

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
  AiChatCubit(
    this._sendMessage,
    this._repository, {
    required String welcome,
    String sessionId = '',
  }) : super(
         AiChatState(
           messages: <AiChatMessage>[
             AiChatMessage(
               role: 'assistant',
               content: welcome,
               chatId: sessionId,
               responseKind: 'guidance',
               title: 'How can I help?',
               items: const <String>[
                 'Material and design suggestions',
                 'Estimate preparation',
                 'Support Team connection',
               ],
               actions: const <AiChatAction>[
                 AiChatAction(
                   id: 'materials',
                   label: 'Material suggestions',
                   type: 'quick_reply',
                   value: 'Suggest suitable materials for my project',
                 ),
                 AiChatAction(
                   id: 'estimate',
                   label: 'Prepare an estimate',
                   type: 'quick_reply',
                   value: 'Help me prepare my estimate',
                 ),
                 AiChatAction(
                   id: 'support',
                   label: 'Talk to Support',
                   type: 'quick_reply',
                   value: 'Talk to Support Team',
                 ),
               ],
             ),
           ],
         ),
       );

  final SendAiChatMessageUseCase _sendMessage;
  final AiChatRepository _repository;

  Future<void> restoreHistory(String userId) async {
    final normalized = userId.trim();
    if (normalized.isEmpty) return;
    try {
      final restored = await _repository.loadHistory(userId: normalized);
      if (restored.isNotEmpty && !isClosed) {
        emit(state.copyWith(messages: restored, error: ''));
      }
    } catch (_) {
      // A cached/new session remains available when remote history cannot load.
    }
  }

  void attachSupportIdentity({
    required String chatId,
    required String ticketId,
  }) {
    if (state.messages.isEmpty) return;
    final updated = List<AiChatMessage>.from(state.messages);
    updated[updated.length - 1] = updated.last.copyWith(
      chatId: chatId,
      ticketId: ticketId,
    );
    emit(state.copyWith(messages: updated));
  }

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
      final previousIdentity = nextMessages.reversed.firstWhere(
        (message) => message.chatId.isNotEmpty || message.ticketId.isNotEmpty,
        orElse: () => const AiChatMessage(role: 'assistant', content: ''),
      );
      final contextualReply = reply.copyWith(
        chatId: reply.chatId.isEmpty ? previousIdentity.chatId : reply.chatId,
        ticketId: reply.ticketId.isEmpty
            ? previousIdentity.ticketId
            : reply.ticketId,
      );
      emit(
        state.copyWith(
          messages: [...nextMessages, contextualReply],
          loading: false,
          error: '',
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          messages: nextMessages,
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
