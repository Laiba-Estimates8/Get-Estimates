import 'package:app/core/result/result.dart';
import 'package:app/features/messaging/application/usecases/send_support_message_usecase.dart';
import 'package:app/features/messaging/application/usecases/watch_support_chat_usecase.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:app/features/messaging/domain/repositories/support_chat_repository.dart';
import 'package:app/features/messaging/presentation/cubit/live_chat_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

<<<<<<< HEAD
class _MockSupportChatRepository extends Mock implements SupportChatRepository {}
=======
class _MockSupportChatRepository extends Mock
    implements SupportChatRepository {}
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2

void main() {
  late _MockSupportChatRepository repository;

  setUp(() {
    repository = _MockSupportChatRepository();
  });

  test('loads support messages through the support chat use case', () async {
    when(() => repository.watchSupportChat()).thenAnswer(
      (_) => Stream.value(
        const Success(
          SupportChatSnapshot(
            availability: MessagingAvailability.available,
            currentUserId: 'vendor-1',
            title: 'Support',
            messages: [
              SupportChatMessage(
                id: 'msg-1',
                senderId: 'vendor-1',
                text: 'Hello',
                createdAt: null,
              ),
            ],
          ),
        ),
      ),
    );

    final cubit = LiveChatCubit(
      WatchSupportChatUseCase(repository),
      SendSupportMessageUseCase(repository),
    );
    await cubit.start();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.snapshot.messages, hasLength(1));
    expect(cubit.state.snapshot.messages.first.text, 'Hello');
    await cubit.close();
  });

  test('sends support messages through the use case', () async {
<<<<<<< HEAD
    when(() => repository.sendMessage(any())).thenAnswer(
      (_) async => const Success<void>(null),
    );
=======
    when(
      () => repository.sendMessage(any()),
    ).thenAnswer((_) async => const Success<void>(null));
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2

    final cubit = LiveChatCubit(
      WatchSupportChatUseCase(repository),
      SendSupportMessageUseCase(repository),
    );
    await cubit.send('Need help');

    expect(cubit.state.sending, isFalse);
    verify(() => repository.sendMessage('Need help')).called(1);
    await cubit.close();
  });
}
