import 'package:app/features/estimates/shared/application/usecases/save_saved_project_usecase.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:app/features/estimates/shared/domain/repositories/estimate_publish_repository.dart';

class PublishSavedProjectUseCase {
  const PublishSavedProjectUseCase(
    this._saveSavedProject,
    this._publishRepository,
  );

  final SaveSavedProjectUseCase _saveSavedProject;
  final EstimatePublishRepository _publishRepository;

  Future<void> call(SavedProject project, {bool triggerGlow = true}) async {
    await _publishRepository.publishSavedProject(project);
    await _saveSavedProject(project, triggerGlow: triggerGlow);
  }
}
