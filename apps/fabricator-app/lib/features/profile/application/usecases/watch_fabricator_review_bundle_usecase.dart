import 'package:app/core/result/result.dart';
import 'package:app/features/profile/domain/entities/fabricator_review_models.dart';
import 'package:app/features/profile/domain/repositories/fabricator_profile_reviews_repository.dart';

class WatchFabricatorReviewBundleUseCase {
  const WatchFabricatorReviewBundleUseCase(this._repository);

  final FabricatorProfileReviewsRepository _repository;

  Stream<Result<FabricatorReviewBundle>> call({
    required String fabricatorId,
  }) {
    return _repository.watchReviewBundle(fabricatorId: fabricatorId);
  }
}
