import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';

class WatchBidProjectViewUseCase {
  const WatchBidProjectViewUseCase(this._repository);

  final HomeownerBidProjectsRepositoryContract _repository;

  Stream<HomeownerBidProjectView?> call(String bidProjectId) {
    return _repository.watchBidProjectView(bidProjectId);
  }
}
