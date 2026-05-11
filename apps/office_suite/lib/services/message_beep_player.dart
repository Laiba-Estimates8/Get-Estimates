import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Lazily constructed: a top-level [AudioPlayer] broke Flutter web startup
/// (library load happened before engine init finished on some browsers).
Uint8List? _cachedWav;
AudioPlayer? _player;

Future<void> playMessageBeep() async {
  try {
    _cachedWav ??= _generateBeepWav(
      frequencyHz: 880,
      durationMs: 120,
      sampleRate: 44100,
    );
    _player ??= AudioPlayer();
    await _player!.play(BytesSource(_cachedWav!), volume: 1.0);
  } catch (_) {
    // Silent fallback if platform blocks autoplay/audio.
  }
}

Uint8List _generateBeepWav({
  required int frequencyHz,
  required int durationMs,
  required int sampleRate,
}) {
  final int sampleCount = (sampleRate * durationMs / 1000).round();
  final int dataSize = sampleCount * 2; // 16-bit mono
  final int fileSize = 36 + dataSize;

  final bytes = BytesBuilder();

  void writeString(String s) => bytes.add(s.codeUnits);
  void writeUint32LE(int v) => bytes.add([
        v & 0xff,
        (v >> 8) & 0xff,
        (v >> 16) & 0xff,
        (v >> 24) & 0xff,
      ]);
  void writeUint16LE(int v) => bytes.add([
        v & 0xff,
        (v >> 8) & 0xff,
      ]);

  writeString('RIFF');
  writeUint32LE(fileSize);
  writeString('WAVE');
  writeString('fmt ');
  writeUint32LE(16); // PCM chunk size
  writeUint16LE(1); // PCM format
  writeUint16LE(1); // mono
  writeUint32LE(sampleRate);
  writeUint32LE(sampleRate * 2); // byte rate
  writeUint16LE(2); // block align
  writeUint16LE(16); // bits per sample
  writeString('data');
  writeUint32LE(dataSize);

  for (var i = 0; i < sampleCount; i++) {
    final t = i / sampleRate;
    final envelope = math.exp(-5.0 * t); // short decay for clean beep
    final sample = (math.sin(2 * math.pi * frequencyHz * t) * 0.25 * envelope);
    final int pcm = (sample * 32767).round().clamp(-32768, 32767);
    writeUint16LE(pcm & 0xFFFF);
  }

  return bytes.toBytes();
}
