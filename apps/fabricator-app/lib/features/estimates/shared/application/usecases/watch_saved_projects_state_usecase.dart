import 'package:app/features/estimates/shared/domain/entities/saved_projects_state.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_projects_repository.dart';

class WatchSavedProjectsStateUseCase {
  const WatchSavedProjectsStateUseCase(this._repository);

  final SavedProjectsRepository _repository;

  Stream<SavedProjectsStateEntity> call() {
    return _repository.watchState();
  }
}
