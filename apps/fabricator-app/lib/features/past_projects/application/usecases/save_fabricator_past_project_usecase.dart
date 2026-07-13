import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:app/features/past_projects/domain/repositories/fabricator_past_projects_repository.dart';

class SaveFabricatorPastProjectUseCase {
  SaveFabricatorPastProjectUseCase(this._repository);

  final FabricatorPastProjectsRepository _repository;

  Future<void> call(FabricatorPastProject project) {
    return _repository.saveProject(project);
  }
}
