import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:app/features/past_projects/domain/repositories/fabricator_past_projects_repository.dart';

class LoadFabricatorPastProjectUseCase {
  LoadFabricatorPastProjectUseCase(this._repository);

  final FabricatorPastProjectsRepository _repository;

  Future<FabricatorPastProject?> call(String projectId) {
    return _repository.loadProjectById(projectId);
  }
}
