import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class QueueCipher {
  static const _storageKey = 'monitoring_queue_aes_key_v1';
  final FlutterSecureStorage _secureStorage;
  final AesGcm _algorithm = AesGcm.with256bits();
  SecretKey? _secretKey;

  QueueCipher({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  QueueCipher.forTesting(List<int> keyBytes)
      : _secureStorage = const FlutterSecureStorage(),
        _secretKey = SecretKey(keyBytes);

  Future<void> init() async {
    if (_secretKey != null) return;

    final storedKey = await _secureStorage.read(key: _storageKey);
    if (storedKey != null) {
      final keyBytes = base64Url.decode(storedKey);
      if (keyBytes.length != 32) {
        throw StateError('Stored monitoring queue key has an invalid length');
      }
      _secretKey = SecretKey(keyBytes);
      return;
    }

    final generated = await _algorithm.newSecretKey();
    final keyBytes = await generated.extractBytes();
    await _secureStorage.write(
      key: _storageKey,
      value: base64UrlEncode(keyBytes),
    );
    _secretKey = SecretKey(keyBytes);
  }

  Future<String> encrypt(String plaintext, {required String recordId}) async {
    await init();
    final box = await _algorithm.encrypt(
      utf8.encode(plaintext),
      secretKey: _secretKey!,
      aad: utf8.encode(recordId),
    );
    return base64UrlEncode(box.concatenation());
  }

  Future<String> decrypt(String encoded, {required String recordId}) async {
    await init();
    final box = SecretBox.fromConcatenation(
      base64Url.decode(encoded),
      nonceLength: _algorithm.nonceLength,
      macLength: _algorithm.macAlgorithm.macLength,
    );
    final clearText = await _algorithm.decrypt(
      box,
      secretKey: _secretKey!,
      aad: utf8.encode(recordId),
    );
    return utf8.decode(clearText);
  }
}
