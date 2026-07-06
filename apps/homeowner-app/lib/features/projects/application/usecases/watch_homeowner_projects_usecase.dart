import 'package:app/features/projects/domain/entities/homeowner_project.dart';
import 'package:app/features/projects/domain/repositories/homeowner_projects_repository.dart';

class WatchHomeownerProjectsUseCase {
  WatchHomeownerProjectsUseCase(this._repository);

  final HomeownerProjectsRepository _repository;

  Stream<List<HomeownerProject>> call(String homeownerId) {
    return _repository.watchProjects(homeownerId);
  }
}
