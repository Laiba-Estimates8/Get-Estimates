import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:app/features/auth/domain/entities/auth_session_user.dart';

class CreatePhoneCredentialUseCase {
  CreatePhoneCredentialUseCase(this._repository);

  final AuthSessionRepository _repository;

  AuthPhoneCredential call({
    required String verificationId,
    required String smsCode,
  }) {
    return _repository.createPhoneCredential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
  }
}
