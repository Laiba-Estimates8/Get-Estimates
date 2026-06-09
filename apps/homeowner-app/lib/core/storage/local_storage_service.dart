import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

/// App-wide persisted flags for startup routing and session hints.
class LocalStorageService {
  LocalStorageService._();
  static final LocalStorageService instance = LocalStorageService._();

  static const String _kHasSeenOnboarding = 'hasSeenOnboarding';
  static const String _kIsLoggedIn = 'isLoggedIn';
  static const String _kQuickSignInEnabled = 'quickSignInEnabled';
  static const String _kThemeMode = 'themeMode';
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
    return;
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

  Future<void> clearRetiredQuickSignInFlags() async {
    await ensureInitialized();
    await _prefs!.remove(_kQuickSignInEnabled);
    await _prefs!.remove(_kLegacyHasSetupBiometrics);
  }

  // --- themeMode ---

  ThemeMode get themeMode {
    final raw = _prefs?.getString(_kThemeMode);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode value) async {
    await ensureInitialized();
    final raw = switch (value) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs!.setString(_kThemeMode, raw);
  }
}
