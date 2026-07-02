import 'package:app/features/auth/data/repositories/fabricator_verification_repository_impl.dart';
import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';

class SubmitFabricatorVerificationUseCase {
  SubmitFabricatorVerificationUseCase(this._repository);

  final FabricatorVerificationRepositoryImpl _repository;

  Future<void> call(FabricatorVerificationSubmission submission) {
    return _repository.submitVerification(submission);
  }
}
