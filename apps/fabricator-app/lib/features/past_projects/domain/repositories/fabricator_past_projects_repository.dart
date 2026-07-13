import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';

abstract class FabricatorPastProjectsRepository {
  Stream<List<FabricatorPastProject>> watchProjects();

  Future<FabricatorPastProject?> loadProjectById(String projectId);

  Future<void> saveProject(FabricatorPastProject project);

  Future<void> reorderProjects(List<String> orderedIds);
}
