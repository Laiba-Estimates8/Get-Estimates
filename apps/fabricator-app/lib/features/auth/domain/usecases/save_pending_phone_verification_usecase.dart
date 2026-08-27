import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';

class SavePendingPhoneVerificationUseCase {
  SavePendingPhoneVerificationUseCase(this._repository);

  final AuthFlowRepository _repository;

  Future<void> call({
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
    return _repository.savePendingPhoneVerification(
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
}
