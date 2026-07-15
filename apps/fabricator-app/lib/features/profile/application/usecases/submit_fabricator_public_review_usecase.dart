import 'package:app/core/result/result.dart';
import 'package:app/features/profile/domain/entities/fabricator_review_models.dart';
import 'package:app/features/profile/domain/repositories/fabricator_profile_reviews_repository.dart';

class SubmitFabricatorPublicReviewUseCase {
  const SubmitFabricatorPublicReviewUseCase(this._repository);

  final FabricatorProfileReviewsRepository _repository;

  Future<Result<void>> call(SubmitFabricatorPublicReviewInput input) {
    return _repository.submitPublicReview(input);
  }
}
