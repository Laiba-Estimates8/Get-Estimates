import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';

class WatchBidThreadsUseCase {
  const WatchBidThreadsUseCase(this._repository);

  final FabricatorBidProjectsRepositoryContract _repository;

  Stream<List<FabricatorBidThreadSummary>> call() {
    return _repository.watchBidThreads();
  }
}
