import 'dart:math';

import 'package:app/core/persistence/storage/hive_box_names.dart';
import 'package:hive_flutter/hive_flutter.dart';

class HomeownerHiveStorage {
  HomeownerHiveStorage._(this._bootstrapBox);

  static const String _kGuestScopeId = 'guest_scope_id';

  final Box<dynamic> _bootstrapBox;

  static Future<HomeownerHiveStorage> initialize({
    required List<int> encryptionKeyBytes,
  }) async {
    await Hive.initFlutter();
    final bootstrapBox = await Hive.openBox<dynamic>(
      HiveBoxNames.bootstrap,
      encryptionCipher: HiveAesCipher(encryptionKeyBytes),
    );
    return HomeownerHiveStorage._(bootstrapBox);
  }

  String? get guestScopeId => _bootstrapBox.get(_kGuestScopeId) as String?;

  Future<String> ensureGuestScopeId() async {
    final existing = guestScopeId;
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final generated = _generateGuestScopeId();
    await _bootstrapBox.put(_kGuestScopeId, generated);
    return generated;
  }

  String _generateGuestScopeId() {
    const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random.secure();
    final buffer = StringBuffer('guest_');
    for (var index = 0; index < 24; index++) {
      buffer.write(alphabet[random.nextInt(alphabet.length)]);
    }
    return buffer.toString();
  }
}
