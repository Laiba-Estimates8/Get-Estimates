import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';

class LoadBidProjectContextUseCase {
  const LoadBidProjectContextUseCase(this._repository);

  final FabricatorBidProjectsRepositoryContract _repository;

  Future<FabricatorBidProjectContext> call(String projectId) {
    return _repository.loadBidProjectContext(projectId);
  }
}
