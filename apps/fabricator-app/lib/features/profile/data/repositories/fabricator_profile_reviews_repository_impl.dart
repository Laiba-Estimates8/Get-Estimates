import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/profile/data/datasources/profile_reviews_remote_datasource.dart';
import 'package:app/features/profile/domain/entities/fabricator_review_models.dart';
import 'package:app/features/profile/domain/repositories/fabricator_profile_reviews_repository.dart';

class FabricatorProfileReviewsRepositoryImpl
    implements FabricatorProfileReviewsRepository {
  FabricatorProfileReviewsRepositoryImpl(this._remoteDataSource);

  final ProfileReviewsRemoteDataSource _remoteDataSource;

  @override
  Stream<Result<FabricatorReviewBundle>> watchReviewBundle({
    required String fabricatorId,
  }) async* {
    try {
      await for (final bundle
          in _remoteDataSource.watchReviewBundle(fabricatorId: fabricatorId)) {
        yield Success<FabricatorReviewBundle>(bundle);
      }
    } catch (error) {
      yield ResultFailure<FabricatorReviewBundle>(
        PersistenceFailure('$error'),
      );
    }
  }

  @override
  Future<Result<void>> submitPublicReview(
    SubmitFabricatorPublicReviewInput input,
  ) async {
    try {
      await _remoteDataSource.submitPublicReview(input);
      return const Success<void>(null);
    } catch (error) {
      return ResultFailure<void>(PersistenceFailure('$error'));
    }
  }
}
