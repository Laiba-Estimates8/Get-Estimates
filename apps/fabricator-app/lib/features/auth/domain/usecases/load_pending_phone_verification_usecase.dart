import 'package:app/features/auth/domain/entities/pending_phone_verification.dart';
import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';

class LoadPendingPhoneVerificationUseCase {
  LoadPendingPhoneVerificationUseCase(this._repository);

  final AuthFlowRepository _repository;

  PendingPhoneVerification? call() =>
      _repository.loadPendingPhoneVerification();
}
