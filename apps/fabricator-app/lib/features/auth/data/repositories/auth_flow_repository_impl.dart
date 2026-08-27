import 'package:app/features/auth/data/datasources/auth_flow_local_datasource.dart';
import 'package:app/features/auth/data/mappers/auth_sign_up_draft_mapper.dart';
import 'package:app/features/auth/data/mappers/pending_phone_verification_mapper.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/entities/pending_phone_verification.dart';
import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';

class AuthFlowRepositoryImpl implements AuthFlowRepository {
  AuthFlowRepositoryImpl(this._localDataSource);

  final AuthFlowLocalDataSource _localDataSource;

  @override
  AuthSignUpDraft loadDraft() {
    return _localDataSource.loadDraft().toEntity();
  }

  @override
  Future<void> saveDraft(AuthSignUpDraft draft) {
    return _localDataSource.saveDraft(draft.toModel());
  }

  @override
  Future<void> clearDraft() {
    return _localDataSource.clearDraft();
  }

  @override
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
    return _localDataSource.savePendingPhoneVerification(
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

  @override
  PendingPhoneVerification? loadPendingPhoneVerification() {
    return _localDataSource.loadPendingPhoneVerification()?.toEntity();
  }

  @override
  Future<void> updatePendingPhoneVerificationId(String verificationId) {
    return _localDataSource.updatePendingPhoneVerificationId(verificationId);
  }

  @override
  Future<void> updatePendingPhoneVerificationHybridState({
    String? channel,
    String? sessionId,
    int? cooldownSeconds,
    int? resendAttempt,
    bool? phoneFallbackUnlocked,
    String? verificationId,
  }) {
    return _localDataSource.updatePendingPhoneVerificationHybridState(
      channel: channel,
      sessionId: sessionId,
      cooldownSeconds: cooldownSeconds,
      resendAttempt: resendAttempt,
      phoneFallbackUnlocked: phoneFallbackUnlocked,
      verificationId: verificationId,
    );
  }

  @override
  Future<void> clearPendingPhoneVerification() {
    return _localDataSource.clearPendingPhoneVerification();
  }

  @override
  Future<void> setLoggedIn(bool value) {
    return _localDataSource.setLoggedIn(value);
  }

  @override
  Future<void> setHasAuthenticatedAccount(bool value) {
    return _localDataSource.setHasAuthenticatedAccount(value);
  }
}
