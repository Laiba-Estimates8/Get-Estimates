import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class HomeownerLocalEncryptionKeys {
  const HomeownerLocalEncryptionKeys({
    required this.databasePassphrase,
    required this.hiveAesKeyBytes,
  });

  final String databasePassphrase;
  final List<int> hiveAesKeyBytes;
}

class HomeownerLocalEncryptionService {
  HomeownerLocalEncryptionService({
    FlutterSecureStorage? secureStorage,
  }) : _secureStorage = secureStorage ?? _defaultSecureStorage;

  static const _defaultSecureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const _databasePassphraseKey =
      'homeowner.offline.database_passphrase.v1';
  static const _hiveAesKeyKey = 'homeowner.offline.hive_aes_key.v1';

  final FlutterSecureStorage _secureStorage;

  Future<HomeownerLocalEncryptionKeys> loadOrCreateKeys() async {
    final databasePassphrase =
        await _readOrCreateStringKey(_databasePassphraseKey);
    final hiveAesKeyBase64 = await _readOrCreateStringKey(
      _hiveAesKeyKey,
      byteLength: 32,
    );
    return HomeownerLocalEncryptionKeys(
      databasePassphrase: databasePassphrase,
      hiveAesKeyBytes: base64Decode(hiveAesKeyBase64),
    );
  }

  Future<String> _readOrCreateStringKey(
    String storageKey, {
    int byteLength = 48,
  }) async {
    final existing = await _secureStorage.read(key: storageKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final generated = _generateBase64Secret(byteLength);
    await _secureStorage.write(key: storageKey, value: generated);
    return generated;
  }

  String _generateBase64Secret(int byteLength) {
    final random = Random.secure();
    final bytes = List<int>.generate(
      byteLength,
      (_) => random.nextInt(256),
      growable: false,
    );
    return base64Encode(bytes);
  }
}
