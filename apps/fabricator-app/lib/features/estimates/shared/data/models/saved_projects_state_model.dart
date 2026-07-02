import 'package:app/features/estimates/shared/data/models/saved_project_model.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_projects_state.dart';

class SavedProjectsStateModel {
  const SavedProjectsStateModel({
    this.projects = const <SavedProjectModel>[],
    this.showGlow = false,
  });

  final List<SavedProjectModel> projects;
  final bool showGlow;

  SavedProjectsStateEntity toEntity() {
    return SavedProjectsStateEntity(
      projects: projects.map((item) => item.toEntity()).toList(growable: false),
      showGlow: showGlow,
    );
  }
}
