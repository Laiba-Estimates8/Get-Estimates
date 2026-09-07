import 'package:app/core/result/result.dart';
import 'package:app/features/notifications/domain/repositories/notifications_repository.dart';

class MarkNotificationReadUseCase {
  const MarkNotificationReadUseCase(this._repository);
  final NotificationsRepository _repository;
  Future<Result<void>> call(String id) => _repository.markRead(id);
}
