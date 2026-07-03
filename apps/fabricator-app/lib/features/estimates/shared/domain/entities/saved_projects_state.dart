import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';

class SavedProjectsStateEntity {
  const SavedProjectsStateEntity({
    this.projects = const <SavedProject>[],
    this.showGlow = false,
  });

  final List<SavedProject> projects;
  final bool showGlow;
}
