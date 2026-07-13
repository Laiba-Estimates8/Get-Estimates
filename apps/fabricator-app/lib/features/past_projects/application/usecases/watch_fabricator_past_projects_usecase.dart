import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:app/features/past_projects/domain/repositories/fabricator_past_projects_repository.dart';

class WatchFabricatorPastProjectsUseCase {
  WatchFabricatorPastProjectsUseCase(this._repository);

  final FabricatorPastProjectsRepository _repository;

  Stream<List<FabricatorPastProject>> call() => _repository.watchProjects();
}
