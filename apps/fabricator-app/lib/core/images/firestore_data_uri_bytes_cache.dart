import 'dart:convert';

import 'package:flutter/foundation.dart';

Uint8List? decodeFirestoreDataUriToBytes(String dataUri) {
  final index = dataUri.indexOf('base64,');
  if (index == -1) return null;
  try {
    return Uint8List.fromList(base64Decode(dataUri.substring(index + 7)));
  } catch (_) {
    return null;
  }
}

class FirestoreDataUriBytesCache {
  FirestoreDataUriBytesCache._();

  static const int _maxEntries = 64;
  static final Map<String, Uint8List> _bytes = {};
  static final Map<String, Future<Uint8List?>> _inFlight = {};

  static Future<Uint8List?> bytesFor(String dataUri) {
    final key = dataUri.trim();
    if (key.isEmpty) return Future.value(null);

    final hit = _bytes[key];
    if (hit != null) return Future.value(hit);

    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = compute(decodeFirestoreDataUriToBytes, key)
        .then((decoded) {
          _inFlight.remove(key);
          if (decoded != null && decoded.isNotEmpty) {
            if (_bytes.length >= _maxEntries && _bytes.isNotEmpty) {
              _bytes.remove(_bytes.keys.first);
            }
            _bytes[key] = decoded;
          }
          return decoded;
        })
        .catchError((_) {
          _inFlight.remove(key);
          return null;
        });

    _inFlight[key] = future;
    return future;
  }

  static Future<void> warmDataUris(
    Iterable<String> uris, {
    int limit = 24,
  }) async {
    final batch = <Future<Uint8List?>>[];
    var count = 0;
    for (final raw in uris) {
      if (count >= limit) break;
      final value = raw.trim();
      if (!value.startsWith('data:image/') || !value.contains('base64,')) {
        continue;
      }
      batch.add(bytesFor(value));
      count++;
    }
    if (batch.isEmpty) return;
    await Future.wait(batch);
  }
}
