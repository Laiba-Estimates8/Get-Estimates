import 'package:app/features/projects/domain/entities/homeowner_project.dart';

abstract class HomeownerProjectsRepository {
  Stream<List<HomeownerProject>> watchProjects(String homeownerId);

  Future<List<HomeownerProject>> loadProjects(String homeownerId);
}
