import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Sound + haptic when the homeowner receives a new message from the fabricator.
class BidChatIncomingFeedback {
  BidChatIncomingFeedback._();

  static final AudioPlayer _player = AudioPlayer();

  static Future<void> play() async {
    // Single short vibration (distinct from the heavier in-app estimate haptics).
    HapticFeedback.lightImpact();
    try {
      await _player.stop();
      await _player.play(AssetSource('assets/sounds/chat_notification.mp3'));
    } catch (_) {}
  }
}
