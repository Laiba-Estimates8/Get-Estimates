import 'package:app/features/projects/domain/entities/homeowner_project.dart';
import 'package:app/features/projects/domain/repositories/homeowner_projects_repository.dart';

class LoadHomeownerProjectsUseCase {
  LoadHomeownerProjectsUseCase(this._repository);

  final HomeownerProjectsRepository _repository;

  Future<List<HomeownerProject>> call(String homeownerId) {
    return _repository.loadProjects(homeownerId);
  }
}
