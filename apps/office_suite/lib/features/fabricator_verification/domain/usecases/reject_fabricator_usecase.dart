import '../entities/reviewer_context.dart';
import '../repositories/fabricator_verification_repository.dart';

class RejectFabricatorUseCase {
  const RejectFabricatorUseCase(this._repository);

  final FabricatorVerificationRepository _repository;

  Future<void> call(
    String uid,
    ReviewerContext reviewerContext, {
    String? reason,
  }) {
    return _repository.rejectFabricator(uid, reviewerContext, reason: reason);
  }
}
