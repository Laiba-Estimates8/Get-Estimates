import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';

class AcceptBidUseCase {
  const AcceptBidUseCase(this._repository);

  final HomeownerBidProjectsRepositoryContract _repository;

  Future<void> call({
    required String bidProjectId,
    required HomeownerBidResponse response,
  }) {
    return _repository.acceptBid(
      bidProjectId: bidProjectId,
      response: response,
    );
  }
}
