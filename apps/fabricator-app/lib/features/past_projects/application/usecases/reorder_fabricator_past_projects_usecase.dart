import 'package:app/features/past_projects/domain/repositories/fabricator_past_projects_repository.dart';

class ReorderFabricatorPastProjectsUseCase {
  ReorderFabricatorPastProjectsUseCase(this._repository);

  final FabricatorPastProjectsRepository _repository;

  Future<void> call(List<String> orderedIds) {
    return _repository.reorderProjects(orderedIds);
  }
}
