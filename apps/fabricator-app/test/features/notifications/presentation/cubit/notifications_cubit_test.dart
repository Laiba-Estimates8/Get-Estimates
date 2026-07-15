import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/notifications/application/usecases/watch_notifications_usecase.dart';
import 'package:app/features/notifications/domain/entities/fabricator_notification_item.dart';
import 'package:app/features/notifications/domain/entities/notifications_snapshot.dart';
import 'package:app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:app/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationsRepository extends Mock
    implements NotificationsRepository {}

void main() {
  late _MockNotificationsRepository repository;

  setUp(() {
    repository = _MockNotificationsRepository();
  });

  test(
    'loads notifications through the notifications watch use case',
    () async {
      when(() => repository.watchNotifications()).thenAnswer(
        (_) => Stream.value(
          Success(
            NotificationsSnapshot(
              availability: NotificationsAvailability.available,
              currentUserId: 'fab-1',
              items: const [
                FabricatorNotificationItem(
                  id: 'n1',
                  title: 'Estimate Saved',
                  body: 'Your estimate was saved.',
                  type: 'estimate_saved',
                  createdAt: null,
                  isRead: false,
                  action: '',
                  storyId: '',
                  ownerId: '',
                ),
              ],
            ),
          ),
        ),
      );

      final cubit = NotificationsCubit(WatchNotificationsUseCase(repository));
      await cubit.start();
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.loading, isFalse);
      expect(cubit.state.snapshot.currentUserId, 'fab-1');
      expect(cubit.state.snapshot.hasUnread, isTrue);
      expect(cubit.state.snapshot.items, hasLength(1));
      await cubit.close();
    },
  );

  test(
    'captures notification failures without clearing cached state shape',
    () async {
      when(() => repository.watchNotifications()).thenAnswer(
        (_) => Stream.value(
          ResultFailure(
            const UnknownFailure('Could not load notifications right now.'),
          ),
        ),
      );

      final cubit = NotificationsCubit(WatchNotificationsUseCase(repository));
      await cubit.start();
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.loading, isFalse);
      expect(cubit.state.error, 'Could not load notifications right now.');
      expect(
        cubit.state.snapshot.availability,
        NotificationsAvailability.requiresSignIn,
      );
      await cubit.close();
    },
  );
}
