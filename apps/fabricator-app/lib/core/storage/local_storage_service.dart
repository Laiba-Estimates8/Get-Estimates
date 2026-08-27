import 'dart:convert';

import 'package:app/features/auth/domain/entities/fabricator_auth_intent.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PendingPhoneAuthSession {
  const PendingPhoneAuthSession({
    required this.phoneNumber,
    required this.flow,
    required this.fullName,
    required this.city,
    required this.startedAtMs,
    required this.allowProfileCompletion,
    this.channel = 'whatsapp',
    this.sessionId,
    this.cooldownSeconds = 60,
    this.resendAttempt = 0,
    this.phoneFallbackUnlocked = false,
    this.verificationId,
  });

  final String phoneNumber;
  final String flow;
  final String fullName;
  final String city;
  final int startedAtMs;
  final bool allowProfileCompletion;
  final String channel;
  final String? sessionId;
  final int cooldownSeconds;
  final int resendAttempt;
  final bool phoneFallbackUnlocked;
  final String? verificationId;

  bool get hasVerificationId => verificationId?.isNotEmpty ?? false;

  Map<String, Object?> toRouteArguments() {
    return {
      'phoneNumber': phoneNumber,
      if (flow.isNotEmpty) 'flow': flow,
      if (fullName.isNotEmpty) 'fullName': fullName,
      if (city.isNotEmpty) 'city': city,
      if (allowProfileCompletion) 'allowProfileCompletion': true,
      'channel': channel,
      if (sessionId?.isNotEmpty ?? false) 'sessionId': sessionId,
      'cooldownSeconds': cooldownSeconds,
      'resendAttempt': resendAttempt,
      if (phoneFallbackUnlocked) 'phoneFallbackUnlocked': true,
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

class LocalStorageService {
  LocalStorageService._();
  static final LocalStorageService instance = LocalStorageService._();

  static const String _kHasSeenOnboarding = 'hasSeenOnboarding';
  static const String _kIsLoggedIn = 'isLoggedIn';
  static const String _kHasAuthenticatedAccount = 'hasAuthenticatedAccount';
  static const String _kAuthHistoryMigrationComplete =
      'authHistoryMigrationComplete';
  static const String _kSelectedAuthRole = 'selectedAuthRole';
  static const String _kQuickSignInEnabled = 'quickSignInEnabled';
  static const String _kThemeMode = 'themeMode';
  static const String _kLegacyHasSetupBiometrics = 'has_setup_biometrics';
  static const String _kPendingPhoneAuthPhone = 'pendingPhoneAuth.phone';
  static const String _kPendingPhoneAuthFlow = 'pendingPhoneAuth.flow';
  static const String _kPendingPhoneAuthFullName = 'pendingPhoneAuth.fullName';
  static const String _kPendingPhoneAuthCity = 'pendingPhoneAuth.city';
  static const String _kPendingPhoneAuthVerificationId =
      'pendingPhoneAuth.verificationId';
  static const String _kPendingPhoneAuthChannel = 'pendingPhoneAuth.channel';
  static const String _kPendingPhoneAuthSessionId =
      'pendingPhoneAuth.sessionId';
  static const String _kPendingPhoneAuthCooldownSeconds =
      'pendingPhoneAuth.cooldownSeconds';
  static const String _kPendingPhoneAuthResendAttempt =
      'pendingPhoneAuth.resendAttempt';
  static const String _kPendingPhoneAuthPhoneFallbackUnlocked =
      'pendingPhoneAuth.phoneFallbackUnlocked';
  static const String _kPendingPhoneAuthStartedAt =
      'pendingPhoneAuth.startedAt';
  static const String _kPendingPhoneAuthAllowProfileCompletion =
      'pendingPhoneAuth.allowProfileCompletion';
  static const String _kPendingFabricatorAuthIntent =
      'pendingFabricatorAuthIntent';

  static const Duration pendingPhoneAuthTtl = Duration(minutes: 10);

  SharedPreferences? _prefs;
  Future<void>? _initializing;

  Future<void> ensureInitialized() {
    _initializing ??= _load();
    return _initializing!;
  }

  Future<void> _load() async {
    _prefs = await SharedPreferences.getInstance();
    await _migrateAuthHistory();
  }

  Future<void> _migrateAuthHistory() async {
    final prefs = _prefs!;
    if (prefs.getBool(_kAuthHistoryMigrationComplete) ?? false) return;

    // Existing installations cannot distinguish a never-authenticated guest
    // from an account holder who logged out. Preserve their current behavior
    // rather than unexpectedly replaying onboarding after an update.
    if (!(prefs.getBool(_kHasAuthenticatedAccount) ?? false) &&
        (prefs.getBool(_kHasSeenOnboarding) ?? false) &&
        _isSupportedRole(prefs.getString(_kSelectedAuthRole))) {
      await prefs.setBool(_kHasAuthenticatedAccount, true);
    }
    await prefs.setBool(_kAuthHistoryMigrationComplete, true);
  }

  static bool _isSupportedRole(String? role) {
    final normalized = role?.trim().toLowerCase();
    return normalized == 'fabricator' || normalized == 'architect';
  }

  bool get hasSeenOnboarding => _prefs?.getBool(_kHasSeenOnboarding) ?? false;

  Future<void> setHasSeenOnboarding(bool value) async {
    await ensureInitialized();
    await _prefs!.setBool(_kHasSeenOnboarding, value);
  }

  bool get isLoggedIn => _prefs?.getBool(_kIsLoggedIn) ?? false;

  bool get hasAuthenticatedAccount =>
      _prefs?.getBool(_kHasAuthenticatedAccount) ?? false;

  Future<void> setHasAuthenticatedAccount(bool value) async {
    await ensureInitialized();
    await _prefs!.setBool(_kHasAuthenticatedAccount, value);
  }

  String? get selectedAuthRole => _prefs?.getString(_kSelectedAuthRole);

  Future<void> setSelectedAuthRole(String role) async {
    await ensureInitialized();
    await _prefs!.setString(_kSelectedAuthRole, role);
  }

  Future<void> setIsLoggedIn(bool value) async {
    await ensureInitialized();
    await _prefs!.setBool(_kIsLoggedIn, value);
  }

  Future<void> savePendingPhoneAuth({
    required String phoneNumber,
    required String flow,
    required String fullName,
    String city = '',
    bool allowProfileCompletion = false,
    String channel = 'whatsapp',
    String? sessionId,
    int cooldownSeconds = 60,
    int resendAttempt = 0,
    bool phoneFallbackUnlocked = false,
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
    await _prefs!.setString(_kPendingPhoneAuthChannel, channel);
    if (sessionId?.trim().isNotEmpty ?? false) {
      await _prefs!.setString(_kPendingPhoneAuthSessionId, sessionId!.trim());
    } else {
      await _prefs!.remove(_kPendingPhoneAuthSessionId);
    }
    await _prefs!.setInt(_kPendingPhoneAuthCooldownSeconds, cooldownSeconds);
    await _prefs!.setInt(_kPendingPhoneAuthResendAttempt, resendAttempt);
    await _prefs!.setBool(
      _kPendingPhoneAuthPhoneFallbackUnlocked,
      phoneFallbackUnlocked,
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

  Future<void> updatePendingPhoneAuthHybridState({
    String? channel,
    String? sessionId,
    int? cooldownSeconds,
    int? resendAttempt,
    bool? phoneFallbackUnlocked,
    String? verificationId,
  }) async {
    await ensureInitialized();
    if (channel != null && channel.trim().isNotEmpty) {
      await _prefs!.setString(_kPendingPhoneAuthChannel, channel.trim());
    }
    if (sessionId != null) {
      if (sessionId.trim().isEmpty) {
        await _prefs!.remove(_kPendingPhoneAuthSessionId);
      } else {
        await _prefs!.setString(_kPendingPhoneAuthSessionId, sessionId.trim());
      }
    }
    if (cooldownSeconds != null) {
      await _prefs!.setInt(_kPendingPhoneAuthCooldownSeconds, cooldownSeconds);
    }
    if (resendAttempt != null) {
      await _prefs!.setInt(_kPendingPhoneAuthResendAttempt, resendAttempt);
    }
    if (phoneFallbackUnlocked != null) {
      await _prefs!.setBool(
        _kPendingPhoneAuthPhoneFallbackUnlocked,
        phoneFallbackUnlocked,
      );
    }
    if (verificationId != null) {
      if (verificationId.trim().isEmpty) {
        await _prefs!.remove(_kPendingPhoneAuthVerificationId);
      } else {
        await _prefs!.setString(
          _kPendingPhoneAuthVerificationId,
          verificationId.trim(),
        );
      }
    }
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
      channel: _prefs?.getString(_kPendingPhoneAuthChannel) ?? 'whatsapp',
      sessionId: _prefs?.getString(_kPendingPhoneAuthSessionId),
      cooldownSeconds: _prefs?.getInt(_kPendingPhoneAuthCooldownSeconds) ?? 60,
      resendAttempt: _prefs?.getInt(_kPendingPhoneAuthResendAttempt) ?? 0,
      phoneFallbackUnlocked:
          _prefs?.getBool(_kPendingPhoneAuthPhoneFallbackUnlocked) ?? false,
      verificationId: _prefs?.getString(_kPendingPhoneAuthVerificationId),
      startedAtMs: startedAtMs,
    );
    if (session.channel.trim().toLowerCase() != 'whatsapp') {
      // Do not resume a legacy Firebase Phone Auth verification ID as a
      // WhatsApp session. Startup cleanup removes these old keys; this guard
      // also protects entry points that read storage directly.
      return null;
    }
    return session.isExpired() ? null : session;
  }

  Future<void> clearExpiredPendingPhoneAuth() async {
    await ensureInitialized();
    final channel = _prefs
        ?.getString(_kPendingPhoneAuthChannel)
        ?.trim()
        .toLowerCase();
    if (channel != null && channel.isNotEmpty && channel != 'whatsapp') {
      // Remove pre-migration Firebase Phone Auth state instead of allowing a
      // stale verification ID to survive every app restart.
      await clearPendingPhoneAuth();
      return;
    }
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
    await _prefs!.remove(_kPendingPhoneAuthChannel);
    await _prefs!.remove(_kPendingPhoneAuthSessionId);
    await _prefs!.remove(_kPendingPhoneAuthCooldownSeconds);
    await _prefs!.remove(_kPendingPhoneAuthResendAttempt);
    await _prefs!.remove(_kPendingPhoneAuthPhoneFallbackUnlocked);
    await _prefs!.remove(_kPendingPhoneAuthVerificationId);
    await _prefs!.remove(_kPendingPhoneAuthStartedAt);
  }

  Future<void> savePendingFabricatorAuthIntent(
    FabricatorAuthIntent intent,
  ) async {
    await ensureInitialized();
    await _prefs!.setString(
      _kPendingFabricatorAuthIntent,
      jsonEncode(intent.toJson()),
    );
  }

  FabricatorAuthIntent? getPendingFabricatorAuthIntent() {
    final raw = _prefs?.getString(_kPendingFabricatorAuthIntent);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return FabricatorAuthIntent.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearPendingFabricatorAuthIntent() async {
    await ensureInitialized();
    await _prefs!.remove(_kPendingFabricatorAuthIntent);
  }

  Future<void> clearRetiredQuickSignInFlags() async {
    await ensureInitialized();
    await _prefs!.remove(_kQuickSignInEnabled);
    await _prefs!.remove(_kLegacyHasSetupBiometrics);
  }

  ThemeMode get themeMode {
    final raw = _prefs?.getString(_kThemeMode);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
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
