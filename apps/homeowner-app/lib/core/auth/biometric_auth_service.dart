import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BiometricAuthService {
  BiometricAuthService._();
  static final instance = BiometricAuthService._();

  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  static const String _prefHasSetupBiometrics = 'has_setup_biometrics';
  static const String _securePhoneKey = 'biometric_phone';
  static const String _securePasswordKey = 'biometric_password';

  /// Returns true only when the device has real biometric hardware AND at
  /// least one biometric credential is enrolled.
  ///
  /// `isDeviceSupported()` returns true on emulators (device-credential PIN),
  /// but `canCheckBiometrics` + a non-empty `getAvailableBiometrics()` list
  /// ensures actual fingerprint / face hardware is present and set up.
  Future<bool> canAuthenticate() async {
    final bool canCheckBiometrics = await _localAuth.canCheckBiometrics;
    if (!canCheckBiometrics) return false;
    final List<BiometricType> available =
        await _localAuth.getAvailableBiometrics();
    return available.isNotEmpty;
  }

  /// Determines the available biometric type (Face, Fingerprint, etc.).
  Future<String> getBiometricTypeLabel() async {
    try {
      final List<BiometricType> availableBiometrics =
          await _localAuth.getAvailableBiometrics();
      if (availableBiometrics.contains(BiometricType.face)) return 'FaceID';
      if (availableBiometrics.contains(BiometricType.fingerprint)) return 'Fingerprint';
      return 'Biometric';
    } catch (_) {
      return 'Biometric';
    }
  }

  /// Authenticate the user with biometrics. Returns true if successful.
  ///
  /// local_auth 3.x: `options` wrapper removed — params are now inline.
  /// `stickyAuth` renamed to `persistAcrossBackgrounding`.
  Future<bool> authenticate({String reason = 'Authenticate to sign in'}) async {
    try {
      return await _localAuth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
        biometricOnly: true,
      );
    } on LocalAuthException catch (_) {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Check if the user has previously opted-in and set up Quick Sign-In
  Future<bool> hasSetupQuickSignIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefHasSetupBiometrics) ?? false;
  }

  /// Save credentials securely after user agrees to Quick Sign-In setup
  Future<bool> setupQuickSignIn(String phone, String password) async {
    final bool didAuthenticate = await authenticate(
      reason: 'Verify your identity to enable Quick Sign-In',
    );

    if (didAuthenticate) {
      await _secureStorage.write(key: _securePhoneKey, value: phone);
      await _secureStorage.write(key: _securePasswordKey, value: password);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefHasSetupBiometrics, true);
      return true;
    }
    return false;
  }

  /// Retrieve saved credentials after successful biometric authentication
  Future<Map<String, String>?> performQuickSignIn() async {
    final isSetup = await hasSetupQuickSignIn();
    if (!isSetup) return null;

    final didAuthenticate = await authenticate(
      reason: 'Sign in to your account',
    );

    if (didAuthenticate) {
      final phone = await _secureStorage.read(key: _securePhoneKey);
      final password = await _secureStorage.read(key: _securePasswordKey);
      
      if (phone != null && password != null) {
        return {'phone': phone, 'password': password};
      }
    }
    return null;
  }

  /// Disable Quick Sign-In and clear secure storage
  Future<void> disableQuickSignIn() async {
    await _secureStorage.delete(key: _securePhoneKey);
    await _secureStorage.delete(key: _securePasswordKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefHasSetupBiometrics, false);
  }
}
