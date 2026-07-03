import 'package:flutter/material.dart';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:app/core/auth/homeowner_auth_access.dart';

class PendingPhoneAuthSession {
  const PendingPhoneAuthSession({
    required this.phoneNumber,
    required this.flow,
    required this.fullName,
    required this.city,
    required this.startedAtMs,
    required this.allowProfileCompletion,
    this.verificationId,
  });

  final String phoneNumber;
  final String flow;
  final String fullName;
  final String city;
  final int startedAtMs;
  final bool allowProfileCompletion;
  final String? verificationId;

  bool get hasVerificationId => verificationId?.isNotEmpty ?? false;

  Map<String, Object?> toRouteArguments() {
    return {
      'phoneNumber': phoneNumber,
      if (flow.isNotEmpty) 'flow': flow,
      if (fullName.isNotEmpty) 'fullName': fullName,
      if (city.isNotEmpty) 'city': city,
      if (allowProfileCompletion) 'allowProfileCompletion': true,
      if (hasVerificationId) 'verificationId': verificationId,
      'restoredPhoneAuth': true,
    };
  }

  bool isExpired({DateTime? now}) {
    final current = now ?? DateTime.now();
    final startedAt = DateTime.fromMillisecondsSinceEpoch(startedAtMs);
    return current.difference(startedAt) >
        LocalStorageService.pendingPhoneAuthTtl;
  }
}

/// App-wide persisted flags for startup routing and session hints.
class LocalStorageService {
  LocalStorageService._();
  static final LocalStorageService instance = LocalStorageService._();

  static const String _kHasSeenOnboarding = 'hasSeenOnboarding';
  static const String _kIsLoggedIn = 'isLoggedIn';
  static const String _kQuickSignInEnabled = 'quickSignInEnabled';
  static const String _kThemeMode = 'themeMode';
  static const String _kLegacyHasSetupBiometrics = 'has_setup_biometrics';
  static const String _kPendingPhoneAuthPhone = 'pendingPhoneAuth.phone';
  static const String _kPendingPhoneAuthFlow = 'pendingPhoneAuth.flow';
  static const String _kPendingPhoneAuthFullName = 'pendingPhoneAuth.fullName';
  static const String _kPendingPhoneAuthCity = 'pendingPhoneAuth.city';
  static const String _kPendingPhoneAuthVerificationId =
      'pendingPhoneAuth.verificationId';
  static const String _kPendingPhoneAuthStartedAt =
      'pendingPhoneAuth.startedAt';
  static const String _kPendingPhoneAuthAllowProfileCompletion =
      'pendingPhoneAuth.allowProfileCompletion';
  static const String _kPendingHomeownerAuthIntent =
      'pendingHomeownerAuthIntent';
  static const String _kHasCompletedHomeownerAuthSession =
      'hasCompletedHomeownerAuthSession';

  static const Duration pendingPhoneAuthTtl = Duration(minutes: 10);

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

  bool get hasCompletedHomeownerAuthSession =>
      _prefs?.getBool(_kHasCompletedHomeownerAuthSession) ?? false;

  Future<void> setHasCompletedHomeownerAuthSession(bool value) async {
    await ensureInitialized();
    await _prefs!.setBool(_kHasCompletedHomeownerAuthSession, value);
  }

  Future<void> savePendingPhoneAuth({
    required String phoneNumber,
    required String flow,
    required String fullName,
    String city = '',
    bool allowProfileCompletion = false,
  }) async {
    await ensureInitialized();
    await _prefs!.setString(_kPendingPhoneAuthPhone, phoneNumber);
    await _prefs!.setString(_kPendingPhoneAuthFlow, flow);
    await _prefs!.setString(_kPendingPhoneAuthFullName, fullName);
    await _prefs!.setString(_kPendingPhoneAuthCity, city);
    await _prefs!.setBool(
      _kPendingPhoneAuthAllowProfileCompletion,
      allowProfileCompletion,
    );
    await _prefs!.remove(_kPendingPhoneAuthVerificationId);
    await _prefs!.setInt(
      _kPendingPhoneAuthStartedAt,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<void> updatePendingPhoneAuthVerificationId(
    String verificationId,
  ) async {
    await ensureInitialized();
    if (verificationId.isEmpty) return;
    await _prefs!.setString(_kPendingPhoneAuthVerificationId, verificationId);
  }

  PendingPhoneAuthSession? getPendingPhoneAuth() {
    final phoneNumber = _prefs?.getString(_kPendingPhoneAuthPhone) ?? '';
    final startedAtMs = _prefs?.getInt(_kPendingPhoneAuthStartedAt) ?? 0;
    if (phoneNumber.isEmpty || startedAtMs == 0) return null;

    final session = PendingPhoneAuthSession(
      phoneNumber: phoneNumber,
      flow: _prefs?.getString(_kPendingPhoneAuthFlow) ?? '',
      fullName: _prefs?.getString(_kPendingPhoneAuthFullName) ?? '',
      city: _prefs?.getString(_kPendingPhoneAuthCity) ?? '',
      allowProfileCompletion:
          _prefs?.getBool(_kPendingPhoneAuthAllowProfileCompletion) ?? false,
      verificationId: _prefs?.getString(_kPendingPhoneAuthVerificationId),
      startedAtMs: startedAtMs,
    );
    return session.isExpired() ? null : session;
  }

  Future<void> clearExpiredPendingPhoneAuth() async {
    await ensureInitialized();
    final session = getPendingPhoneAuth();
    if (session != null) return;
    await clearPendingPhoneAuth();
  }

  Future<void> clearPendingPhoneAuth() async {
    await ensureInitialized();
    await _prefs!.remove(_kPendingPhoneAuthPhone);
    await _prefs!.remove(_kPendingPhoneAuthFlow);
    await _prefs!.remove(_kPendingPhoneAuthFullName);
    await _prefs!.remove(_kPendingPhoneAuthCity);
    await _prefs!.remove(_kPendingPhoneAuthAllowProfileCompletion);
    await _prefs!.remove(_kPendingPhoneAuthVerificationId);
    await _prefs!.remove(_kPendingPhoneAuthStartedAt);
  }

  Future<void> savePendingHomeownerAuthIntent(
    HomeownerAuthIntent intent,
  ) async {
    await ensureInitialized();
    await _prefs!.setString(
      _kPendingHomeownerAuthIntent,
      jsonEncode(intent.toJson()),
    );
  }

  HomeownerAuthIntent? getPendingHomeownerAuthIntent() {
    final raw = _prefs?.getString(_kPendingHomeownerAuthIntent);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return HomeownerAuthIntent.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearPendingHomeownerAuthIntent() async {
    await ensureInitialized();
    await _prefs!.remove(_kPendingHomeownerAuthIntent);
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
      _ => ThemeMode.light,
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
