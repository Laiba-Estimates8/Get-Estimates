import 'package:app/core/services/local_storage_service.dart';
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

  AuthSignUpDraftModel loadDraft() => _draft;

  Future<void> saveDraft(AuthSignUpDraftModel draft) async {
    _draft = draft;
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
  }) {
    return _localStorageService.savePendingPhoneAuth(
      phoneNumber: phoneNumber,
      flow: flow,
      fullName: fullName,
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
      startedAtMs: session.startedAtMs,
      verificationId: session.verificationId,
    );
  }

  Future<void> updatePendingPhoneVerificationId(String verificationId) {
    return _localStorageService.updatePendingPhoneAuthVerificationId(
      verificationId,
    );
  }

  Future<void> clearPendingPhoneVerification() {
    return _localStorageService.clearPendingPhoneAuth();
  }

  Future<void> setLoggedIn(bool value) {
    return _localStorageService.setIsLoggedIn(value);
  }
}
