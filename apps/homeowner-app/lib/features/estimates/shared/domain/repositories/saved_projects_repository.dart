import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';

abstract class SavedProjectsRepository {
  List<SavedProject> get currentProjects;

  bool get showGlow;

  void saveProject({
    required String designId,
    required String title,
    String status = 'Open',
    String windowsText = '2 windows',
  });

  void clearGlow();
}
