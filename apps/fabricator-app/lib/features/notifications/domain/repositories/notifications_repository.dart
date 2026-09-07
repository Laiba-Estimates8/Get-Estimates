import 'package:app/core/result/result.dart';
import 'package:app/features/notifications/domain/entities/notifications_snapshot.dart';

abstract class NotificationsRepository {
  Stream<Result<NotificationsSnapshot>> watchNotifications();
  Future<Result<void>> markRead(String id);
}
