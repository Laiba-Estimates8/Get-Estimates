import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/entities/pending_phone_verification.dart';

abstract class AuthFlowRepository {
  AuthSignUpDraft loadDraft();

  Future<void> saveDraft(AuthSignUpDraft draft);

  Future<void> clearDraft();

  Future<void> savePendingPhoneVerification({
    required String phoneNumber,
    required String flow,
    required String fullName,
    String city = '',
    bool allowProfileCompletion = false,
  });

  PendingPhoneVerification? loadPendingPhoneVerification();

  Future<void> updatePendingPhoneVerificationId(String verificationId);

  Future<void> clearPendingPhoneVerification();

  Future<void> setLoggedIn(bool value);
}
