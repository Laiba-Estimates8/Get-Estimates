import 'package:app/features/authentication/data/repositories/fabricator_verification_repository_impl.dart';
import 'package:app/features/authentication/domain/entities/fabricator_verification_submission.dart';

class SubmitFabricatorVerificationUseCase {
  SubmitFabricatorVerificationUseCase(this._repository);

  final FabricatorVerificationRepositoryImpl _repository;

  Future<void> call(FabricatorVerificationSubmission submission) {
    return _repository.submitVerification(submission);
  }
}
