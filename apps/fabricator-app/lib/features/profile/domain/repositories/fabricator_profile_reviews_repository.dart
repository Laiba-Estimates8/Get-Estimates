import 'package:app/core/result/result.dart';
import 'package:app/features/profile/domain/entities/fabricator_review_models.dart';

abstract class FabricatorProfileReviewsRepository {
  Stream<Result<FabricatorReviewBundle>> watchReviewBundle({
    required String fabricatorId,
  });

  Future<Result<void>> submitPublicReview(
    SubmitFabricatorPublicReviewInput input,
  );
}
