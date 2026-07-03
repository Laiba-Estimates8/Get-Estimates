import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';
import 'package:app/features/auth/domain/repositories/fabricator_verification_repository.dart';

class SubmitFabricatorVerificationUseCase {
  SubmitFabricatorVerificationUseCase(this._repository);

  final FabricatorVerificationRepository _repository;

  Future<void> call(FabricatorVerificationSubmission submission) {
    return _repository.submitVerification(submission);
  }
}
