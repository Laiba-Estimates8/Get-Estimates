import 'package:audioplayers/audioplayers.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';

/// Plays the in-app notification chime when a department feed gains a new alert.
///
/// The audio asset lives at `assets/sounds/notification.mp3` (declared in
/// pubspec). We keep a single shared [AudioPlayer] so rapid repeats coalesce
/// instead of spawning new players.
class NotificationSound {
  NotificationSound._();
  static final NotificationSound instance = NotificationSound._();

  final AudioPlayer _player = AudioPlayer(playerId: 'office_suite_alerts')
    ..setReleaseMode(ReleaseMode.stop);

  bool _muted = false;
  DateTime _lastPlayed = DateTime.fromMillisecondsSinceEpoch(0);

  /// Plays the chime once. Subsequent calls within 1.2s are coalesced so a
  /// burst of Firestore snapshots doesn't trigger a stacked replay.
  Future<void> play() async {
    if (_muted) return;
    final now = DateTime.now();
    if (now.difference(_lastPlayed) < const Duration(milliseconds: 1200)) {
      return;
    }
    _lastPlayed = now;
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/notification.mp3'), volume: 0.85);
    } catch (e) {
      // Audio failures are best-effort — never let them break the dashboard.
      OfficeSuiteLogger.warning('notification_sound_error', <String, Object?>{
        'feature': 'notifications',
        'scope': 'notification_sound',
        'action': 'play',
        'outcome': 'error',
        'traceId': OfficeSuiteLogger.ensureTraceId('notifications'),
      }, error: e);
    }
  }

  void setMuted(bool muted) => _muted = muted;
  bool get isMuted => _muted;
}
