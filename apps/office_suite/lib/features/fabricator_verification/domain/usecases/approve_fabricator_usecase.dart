import '../entities/reviewer_context.dart';
import '../repositories/fabricator_verification_repository.dart';

class ApproveFabricatorUseCase {
  const ApproveFabricatorUseCase(this._repository);

  final FabricatorVerificationRepository _repository;

  Future<void> call(String uid, ReviewerContext reviewerContext) {
    return _repository.approveFabricator(uid, reviewerContext);
  }
}
