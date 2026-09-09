import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:hive/hive.dart';

/// Persists retry identity, not message contents or an automatic send queue.
class PublicLeadRetryStore {
  PublicLeadRetryStore({this.boxName = 'public_lead_retry_ids_v1'});

  static final instance = PublicLeadRetryStore();
  final String boxName;
  Future<Box<String>>? _opening;
  Future<void> _tail = Future<void>.value();

  String fingerprint({
    required String uid,
    required String threadId,
    required String text,
    String? imageBase64,
  }) => sha256
      .convert(
        utf8.encode(jsonEncode([uid, threadId, text, imageBase64 ?? ''])),
      )
      .toString();

  Future<T> _serialized<T>(Future<T> Function(Box<String>) action) {
    final result = _tail.then((_) async {
      final box = await (_opening ??= Hive.openBox<String>(boxName));
      return action(box);
    });
    _tail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {
        _opening = null;
      },
    );
    return result;
  }

  Future<String> acquire(String key, String Function() createId) =>
      _serialized((box) async {
        final saved = box.get(key);
        if (saved != null) return saved;
        final id = createId();
        await box.put(key, id);
        await box.flush();
        return id;
      });

  Future<void> complete(String key, String id) => _serialized((box) async {
    if (box.get(key) != id) return;
    await box.delete(key);
    await box.flush();
  });

  Future<void> close() async {
    await _tail;
    final opening = _opening;
    _opening = null;
    if (opening != null) await (await opening).close();
  }
}
