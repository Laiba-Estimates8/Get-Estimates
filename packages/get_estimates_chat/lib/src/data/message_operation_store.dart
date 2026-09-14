import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps retry IDs across restarts without persisting message contents.
class MessageOperationStore {
  static final instance = MessageOperationStore();
  Future<void> _tail = Future<void>.value();

  Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> send({
    required List<String> identity,
    required Future<void> Function(String operationId) submit,
  }) async {
    final key =
        'chat.operation.v1.${sha256.convert(utf8.encode(jsonEncode(identity)))}';
    final id = await _serialize(() async {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getString(key);
      if (existing != null) return existing;
      final random = Random.secure();
      final created = List.generate(
        24,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      if (!await prefs.setString(key, created)) {
        throw StateError('Message retry could not be saved.');
      }
      return created;
    });
    await submit(id);
    await _serialize(() async {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(key) == id) await prefs.remove(key);
    });
  }
}
