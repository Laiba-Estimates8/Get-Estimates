import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CreatePhoneCredentialUseCase {
  CreatePhoneCredentialUseCase(this._repository);

  final AuthSessionRepository _repository;

  PhoneAuthCredential call({
    required String verificationId,
    required String smsCode,
  }) {
    return _repository.createPhoneCredential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
  }
}
