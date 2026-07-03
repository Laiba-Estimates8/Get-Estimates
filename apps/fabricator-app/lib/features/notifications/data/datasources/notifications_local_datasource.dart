import 'package:app/features/notifications/domain/entities/notifications_snapshot.dart';

class NotificationsLocalDataSource {
  NotificationsSnapshot? _snapshot;

  NotificationsSnapshot? loadSnapshot() => _snapshot;

  Future<void> saveSnapshot(NotificationsSnapshot snapshot) async {
    _snapshot = snapshot;
  }

  Future<void> clear() async {
    _snapshot = null;
  }
}
