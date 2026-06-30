import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';

class RejectBidUseCase {
  const RejectBidUseCase(this._repository);

  final HomeownerBidProjectsRepositoryContract _repository;

  Future<void> call({
    required String bidProjectId,
    required HomeownerBidResponse response,
  }) {
    return _repository.rejectBid(
      bidProjectId: bidProjectId,
      response: response,
    );
  }
}
