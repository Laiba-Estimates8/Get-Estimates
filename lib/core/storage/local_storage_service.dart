import 'package:shared_preferences/shared_preferences.dart';

/// App-wide persisted flags for startup routing and session hints.
class LocalStorageService {
  LocalStorageService._();
  static final LocalStorageService instance = LocalStorageService._();

  static const String _kHasSeenOnboarding = 'hasSeenOnboarding';
  static const String _kIsLoggedIn = 'isLoggedIn';
  static const String _kQuickSignInEnabled = 'quickSignInEnabled';

  /// Legacy key from [BiometricAuthService] — migrated once into [_kQuickSignInEnabled].
  static const String _kLegacyHasSetupBiometrics = 'has_setup_biometrics';

  SharedPreferences? _prefs;
  Future<void>? _initializing;

  /// Loads [SharedPreferences]. Safe to call multiple times.
  Future<void> ensureInitialized() {
    _initializing ??= _load();
    return _initializing!;
  }

  Future<void> _load() async {
    _prefs = await SharedPreferences.getInstance();
    await _migrateLegacyQuickSignInFlag();
  }

  Future<void> _migrateLegacyQuickSignInFlag() async {
    final p = _prefs;
    if (p == null) return;
    if (p.containsKey(_kQuickSignInEnabled)) return;
    final legacy = p.getBool(_kLegacyHasSetupBiometrics);
    if (legacy == true) {
      await p.setBool(_kQuickSignInEnabled, true);
    }
  }

  // --- hasSeenOnboarding ---

  bool get hasSeenOnboarding => _prefs?.getBool(_kHasSeenOnboarding) ?? false;

  Future<void> setHasSeenOnboarding(bool value) async {
    await ensureInitialized();
    await _prefs!.setBool(_kHasSeenOnboarding, value);
  }

  // --- isLoggedIn ---

  bool get isLoggedIn => _prefs?.getBool(_kIsLoggedIn) ?? false;

  Future<void> setIsLoggedIn(bool value) async {
    await ensureInitialized();
    await _prefs!.setBool(_kIsLoggedIn, value);
  }

  // --- quickSignInEnabled ---

  bool get quickSignInEnabled =>
      _prefs?.getBool(_kQuickSignInEnabled) ?? false;

  Future<void> setQuickSignInEnabled(bool value) async {
    await ensureInitialized();
    await _prefs!.setBool(_kQuickSignInEnabled, value);
  }
}
