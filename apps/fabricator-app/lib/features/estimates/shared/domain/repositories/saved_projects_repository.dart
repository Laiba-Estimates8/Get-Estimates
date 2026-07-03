import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_projects_state.dart';

abstract class SavedProjectsRepository {
  Stream<SavedProjectsStateEntity> watchState();

  Future<SavedProjectsStateEntity> loadState();

  Future<void> saveProject(SavedProject project, {bool triggerGlow = true});

  Future<void> clearGlow();
}
