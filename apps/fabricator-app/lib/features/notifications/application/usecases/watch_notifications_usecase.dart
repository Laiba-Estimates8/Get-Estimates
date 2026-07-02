import 'package:app/core/result/result.dart';
import 'package:app/features/notifications/domain/entities/notifications_snapshot.dart';
import 'package:app/features/notifications/domain/repositories/notifications_repository.dart';

class WatchNotificationsUseCase {
  WatchNotificationsUseCase(this._repository);

  final NotificationsRepository _repository;

  Stream<Result<NotificationsSnapshot>> call() {
    return _repository.watchNotifications();
  }
}
