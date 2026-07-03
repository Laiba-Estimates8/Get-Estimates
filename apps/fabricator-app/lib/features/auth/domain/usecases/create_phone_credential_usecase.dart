import 'package:app/features/auth/data/repositories/authentication_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CreatePhoneCredentialUseCase {
  CreatePhoneCredentialUseCase(this._repository);

  final AuthenticationRepository _repository;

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
