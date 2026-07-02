import 'package:app/core/result/result.dart';
import 'package:app/features/messaging/application/usecases/watch_messages_inbox_usecase.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:app/features/messaging/domain/repositories/messaging_repository.dart';
import 'package:app/features/messaging/presentation/cubit/messages_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockMessagingRepository extends Mock implements MessagingRepository {}

void main() {
  late _MockMessagingRepository repository;

  setUp(() {
    repository = _MockMessagingRepository();
  });

  test('loads inbox threads through the messaging use case', () async {
    when(() => repository.watchInbox()).thenAnswer(
      (_) => Stream.value(
        const Success(
          MessagesInboxSnapshot(
            availability: MessagingAvailability.available,
            currentUserId: 'vendor-1',
            threads: [
              MessageInboxThread(
                threadId: 'support',
                type: MessagingThreadType.support,
                title: 'Support',
                sender: 'Get Estimates Team',
                preview: 'Start a support conversation',
                updatedAt: null,
                unread: false,
                unreadCount: 0,
              ),
            ],
          ),
        ),
      ),
    );

    final cubit = MessagesCubit(WatchMessagesInboxUseCase(repository));
    await cubit.start();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.snapshot.currentUserId, 'vendor-1');
    expect(cubit.state.snapshot.threads, hasLength(1));
    expect(cubit.state.snapshot.threads.first.title, 'Support');
    await cubit.close();
  });
}
