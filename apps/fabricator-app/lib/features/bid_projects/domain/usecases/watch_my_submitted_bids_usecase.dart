import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';

class WatchMySubmittedBidsUseCase {
  const WatchMySubmittedBidsUseCase(this._repository);

  final FabricatorBidProjectsRepositoryContract _repository;

  Stream<List<FabricatorSubmittedBidProject>> call() {
    return _repository.watchMySubmittedBids();
  }
}
