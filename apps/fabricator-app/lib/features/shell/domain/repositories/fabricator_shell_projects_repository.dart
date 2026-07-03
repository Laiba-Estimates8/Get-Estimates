import 'package:app/features/shell/domain/entities/fabricator_shell_project.dart';

abstract class FabricatorShellProjectsRepository {
  Stream<FabricatorShellProjectsSnapshot> watchProjects();
}
