import 'package:app/features/ai_chat/application/usecases/send_ai_chat_message_usecase.dart';
import 'package:app/features/ai_chat/domain/entities/ai_chat_message.dart';
import 'package:app/features/ai_chat/domain/repositories/ai_chat_repository.dart';
import 'package:app/features/ai_chat/presentation/cubit/ai_chat_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('introduces Esti with the shared concierge actions', () async {
    final repository = _FakeAiChatRepository();
    final cubit = AiChatCubit(
      SendAiChatMessageUseCase(repository),
      repository,
      welcome: homeOwnerAiChatWelcomeMessage,
      sessionId: 'GE-CHAT-HO-TEST',
    );

    final welcome = cubit.state.messages.single;
    expect(welcome.content, homeOwnerAiChatWelcomeMessage);
    expect(welcome.content, contains('I’m Esti'));
    expect(welcome.content, isNot(contains('AI Assistant')));
    expect(welcome.chatId, 'GE-CHAT-HO-TEST');
    expect(welcome.title, 'How can I help?');
    expect(welcome.items, <String>[
      'Material and design suggestions',
      'Estimate preparation',
      'Support Team connection',
    ]);
    expect(welcome.actions.map((action) => action.label), <String>[
      'Material suggestions',
      'Prepare an estimate',
      'Talk to Support',
    ]);

    await cubit.close();
  });

  test(
    'keeps the support ticket attached to the active conversation',
    () async {
      final repository = _FakeAiChatRepository();
      final cubit = AiChatCubit(
        SendAiChatMessageUseCase(repository),
        repository,
        welcome: homeOwnerAiChatWelcomeMessage,
      );

      cubit.attachSupportIdentity(
        chatId: 'homeowner_support_user-1',
        ticketId: 'GE-TKT-HO-USER1',
      );

      expect(cubit.state.messages.single.chatId, 'homeowner_support_user-1');
      expect(cubit.state.messages.single.ticketId, 'GE-TKT-HO-USER1');

      await cubit.submitMessage('My support issue is resolved');

      expect(cubit.state.messages.last.chatId, 'homeowner_support_user-1');
      expect(cubit.state.messages.last.ticketId, 'GE-TKT-HO-USER1');
      await cubit.close();
    },
  );

  test(
    'keeps a failed user message without adding a fake assistant reply',
    () async {
      final repository = _FailingAiChatRepository();
      final cubit = AiChatCubit(
        SendAiChatMessageUseCase(repository),
        repository,
        welcome: homeOwnerAiChatWelcomeMessage,
      );

      await cubit.submitMessage('Help me choose a gate material');

      expect(cubit.state.messages.last.role, 'user');
      expect(
        cubit.state.messages.last.content,
        'Help me choose a gate material',
      );
      expect(cubit.state.error, contains('backend unavailable'));
      await cubit.close();
    },
  );
}

class _FakeAiChatRepository implements AiChatRepository {
  @override
  void close() {}

  @override
  Future<List<AiChatMessage>> loadHistory({required String userId}) async {
    return const <AiChatMessage>[];
  }

  @override
  Future<AiChatMessage> sendMessage({
    required List<AiChatMessage> history,
    required String userMessage,
  }) async {
    return const AiChatMessage(role: 'assistant', content: 'Test reply');
  }
}

class _FailingAiChatRepository extends _FakeAiChatRepository {
  @override
  Future<AiChatMessage> sendMessage({
    required List<AiChatMessage> history,
    required String userMessage,
  }) {
    throw StateError('backend unavailable');
  }
}
