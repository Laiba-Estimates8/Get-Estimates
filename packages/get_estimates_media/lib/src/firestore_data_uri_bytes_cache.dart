import 'dart:convert';
import 'package:flutter/foundation.dart';

Uint8List? decodeFirestoreDataUriToBytes(String dataUri) {
  final marker = dataUri.indexOf('base64,');
  if (marker == -1) return null;
  try {
    return Uint8List.fromList(base64Decode(dataUri.substring(marker + 7)));
  } catch (_) {
    return null;
  }
}

class FirestoreDataUriBytesCache {
  FirestoreDataUriBytesCache._();

  static const int _maxEntries = 64;
  static final Map<String, Uint8List> _bytes = <String, Uint8List>{};
  static final Map<String, Future<Uint8List?>> _inFlight =
      <String, Future<Uint8List?>>{};

  static Future<Uint8List?> bytesFor(String dataUri) {
    final key = dataUri.trim();
    if (key.isEmpty) return Future<Uint8List?>.value();
    final cached = _bytes.remove(key);
    if (cached != null) {
      _bytes[key] = cached;
      return Future<Uint8List?>.value(cached);
    }
    final pending = _inFlight[key];
    if (pending != null) return pending;
    final future = compute(decodeFirestoreDataUriToBytes, key).then(
      (value) {
        _inFlight.remove(key);
        if (value != null && value.isNotEmpty) {
          if (_bytes.length >= _maxEntries) _bytes.remove(_bytes.keys.first);
          _bytes[key] = value;
        }
        return value;
      },
      onError: (_) {
        _inFlight.remove(key);
        return null;
      },
    );
    _inFlight[key] = future;
    return future;
  }

  static Future<void> warmDataUris(
    Iterable<String> uris, {
    int limit = 24,
  }) async {
    final tasks = uris
        .where((uri) => uri.startsWith('data:image/'))
        .take(limit)
        .map(bytesFor);
    await Future.wait(tasks);
  }
}
