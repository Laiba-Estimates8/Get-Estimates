import 'package:app/core/storage/local_storage_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class RetiredQuickSignInCleanup {
  RetiredQuickSignInCleanup._();

  static const _secureStorage = FlutterSecureStorage();
  static const _securePhoneKey = 'biometric_phone';
  static const _securePasswordKey = 'biometric_password';

  static Future<void> run() async {
    await LocalStorageService.instance.clearRetiredQuickSignInFlags();
    await _secureStorage.delete(key: _securePhoneKey);
    await _secureStorage.delete(key: _securePasswordKey);
  }
}
