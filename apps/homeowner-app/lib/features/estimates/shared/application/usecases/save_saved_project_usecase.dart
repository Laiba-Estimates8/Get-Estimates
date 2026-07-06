import 'package:app/features/estimates/shared/domain/repositories/saved_projects_repository.dart';

class SaveSavedProjectUseCase {
  SaveSavedProjectUseCase(this._repository);

  final SavedProjectsRepository _repository;

  void call({
    required String designId,
    required String title,
    String status = 'Open',
    String windowsText = '2 windows',
  }) {
    _repository.saveProject(
      designId: designId,
      title: title,
      status: status,
      windowsText: windowsText,
    );
  }
}
