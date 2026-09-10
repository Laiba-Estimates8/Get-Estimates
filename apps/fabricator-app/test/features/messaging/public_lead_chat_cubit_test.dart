import 'dart:async';
import 'package:app/core/result/result.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:app/features/messaging/domain/repositories/public_lead_conversation.dart';
import 'package:app/features/messaging/presentation/cubit/public_lead_chat_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Repository extends Mock implements PublicLeadConversation {}

void main() {
  test(
    'starts with 50 messages and cancels previous subscription when loading earlier',
    () async {
      final repository = _Repository();
      final first = StreamController<Result<PublicLeadChatSnapshot>>();
      final earlier = StreamController<Result<PublicLeadChatSnapshot>>();
      when(
        () => repository.watchThread('thread', limit: 50),
      ).thenAnswer((_) => first.stream);
      when(
        () => repository.watchThread('thread', limit: 100),
      ).thenAnswer((_) => earlier.stream);
      final cubit = PublicLeadChatCubit(
        PublicLeadConversationActions(repository),
      );
      await cubit.open('thread');
      expect(first.hasListener, isTrue);
      expect(cubit.limit, 50);
      await cubit.loadEarlier();
      expect(first.hasListener, isFalse);
      expect(earlier.hasListener, isTrue);
      expect(cubit.limit, 100);
      await cubit.close();
      expect(earlier.hasListener, isFalse);
      await first.close();
      await earlier.close();
    },
  );
}
