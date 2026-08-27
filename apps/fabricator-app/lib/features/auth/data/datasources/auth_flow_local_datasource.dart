import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/data/models/auth_sign_up_draft_model.dart';
import 'package:app/features/auth/data/models/pending_phone_verification_model.dart';

class AuthFlowLocalDataSource {
  AuthFlowLocalDataSource(this._localStorageService);

  final LocalStorageService _localStorageService;

  AuthSignUpDraftModel _draft = const AuthSignUpDraftModel(
    role: 'fabricator',
    fullName: '',
    city: '',
    phoneNumber: '',
    password: '',
  );

  AuthSignUpDraftModel loadDraft() {
    final savedRole = _localStorageService.selectedAuthRole;
    if (savedRole == null || savedRole.isEmpty || savedRole == _draft.role) {
      return _draft;
    }
    return AuthSignUpDraftModel(
      role: savedRole,
      fullName: _draft.fullName,
      city: _draft.city,
      phoneNumber: _draft.phoneNumber,
      password: _draft.password,
    );
  }

  Future<void> saveDraft(AuthSignUpDraftModel draft) async {
    _draft = draft;
    await _localStorageService.setSelectedAuthRole(draft.role);
  }

  Future<void> clearDraft() async {
    _draft = const AuthSignUpDraftModel(
      role: 'fabricator',
      fullName: '',
      city: '',
      phoneNumber: '',
      password: '',
    );
  }

  Future<void> savePendingPhoneVerification({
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
  }) {
    return _localStorageService.savePendingPhoneAuth(
      phoneNumber: phoneNumber,
      flow: flow,
      fullName: fullName,
      city: city,
      allowProfileCompletion: allowProfileCompletion,
      channel: channel,
      sessionId: sessionId,
      cooldownSeconds: cooldownSeconds,
      resendAttempt: resendAttempt,
      phoneFallbackUnlocked: phoneFallbackUnlocked,
    );
  }

  PendingPhoneVerificationModel? loadPendingPhoneVerification() {
    final session = _localStorageService.getPendingPhoneAuth();
    if (session == null) {
      return null;
    }
    return PendingPhoneVerificationModel(
      phoneNumber: session.phoneNumber,
      flow: session.flow,
      fullName: session.fullName,
      city: session.city,
      startedAtMs: session.startedAtMs,
      allowProfileCompletion: session.allowProfileCompletion,
      channel: session.channel,
      cooldownSeconds: session.cooldownSeconds,
      resendAttempt: session.resendAttempt,
      phoneFallbackUnlocked: session.phoneFallbackUnlocked,
      sessionId: session.sessionId,
      verificationId: session.verificationId,
    );
  }

  Future<void> updatePendingPhoneVerificationId(String verificationId) {
    return _localStorageService.updatePendingPhoneAuthVerificationId(
      verificationId,
    );
  }

  Future<void> updatePendingPhoneVerificationHybridState({
    String? channel,
    String? sessionId,
    int? cooldownSeconds,
    int? resendAttempt,
    bool? phoneFallbackUnlocked,
    String? verificationId,
  }) {
    return _localStorageService.updatePendingPhoneAuthHybridState(
      channel: channel,
      sessionId: sessionId,
      cooldownSeconds: cooldownSeconds,
      resendAttempt: resendAttempt,
      phoneFallbackUnlocked: phoneFallbackUnlocked,
      verificationId: verificationId,
    );
  }

  Future<void> clearPendingPhoneVerification() {
    return _localStorageService.clearPendingPhoneAuth();
  }

  Future<void> setLoggedIn(bool value) {
    return _localStorageService.setIsLoggedIn(value);
  }

  Future<void> setHasAuthenticatedAccount(bool value) {
    return _localStorageService.setHasAuthenticatedAccount(value);
  }
}
