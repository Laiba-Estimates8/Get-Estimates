import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';

class WatchOpenBidListingsUseCase {
  const WatchOpenBidListingsUseCase(this._repository);

  final FabricatorBidProjectsRepositoryContract _repository;

  Stream<List<FabricatorBidProjectListing>> call() {
    return _repository.watchOpenBidListings();
  }
}
