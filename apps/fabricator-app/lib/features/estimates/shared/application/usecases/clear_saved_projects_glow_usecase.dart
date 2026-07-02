import 'package:app/features/estimates/shared/domain/repositories/saved_projects_repository.dart';

class ClearSavedProjectsGlowUseCase {
  const ClearSavedProjectsGlowUseCase(this._repository);

  final SavedProjectsRepository _repository;

  Future<void> call() {
    return _repository.clearGlow();
  }
}
