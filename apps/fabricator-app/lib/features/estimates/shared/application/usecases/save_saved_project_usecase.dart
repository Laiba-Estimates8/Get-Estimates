import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_projects_repository.dart';

class SaveSavedProjectUseCase {
  const SaveSavedProjectUseCase(this._repository);

  final SavedProjectsRepository _repository;

  Future<void> call(SavedProject project, {bool triggerGlow = true}) {
    return _repository.saveProject(project, triggerGlow: triggerGlow);
  }
}
