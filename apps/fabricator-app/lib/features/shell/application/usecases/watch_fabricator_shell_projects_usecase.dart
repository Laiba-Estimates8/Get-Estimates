import 'package:app/features/shell/domain/entities/fabricator_shell_project.dart';
import 'package:app/features/shell/domain/repositories/fabricator_shell_projects_repository.dart';

class WatchFabricatorShellProjectsUseCase {
  WatchFabricatorShellProjectsUseCase(this._repository);

  final FabricatorShellProjectsRepository _repository;

  Stream<FabricatorShellProjectsSnapshot> call() {
    return _repository.watchProjects();
  }
}
