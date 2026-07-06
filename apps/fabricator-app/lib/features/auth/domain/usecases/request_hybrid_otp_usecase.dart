import 'package:app/features/auth/application/models/hybrid_otp_request_result.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';

class RequestHybridOtpUseCase {
  RequestHybridOtpUseCase(this._repository);

  final AuthSessionRepository _repository;

  Future<HybridOtpRequestResult> call({
    required String phoneNumber,
    required String flow,
    required String requestedRole,
    String? displayName,
  }) {
    return _repository.requestHybridOtp(
      phoneNumber: phoneNumber,
      flow: flow,
      requestedRole: requestedRole,
      displayName: displayName,
    );
  }
}
