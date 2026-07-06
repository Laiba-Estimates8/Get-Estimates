import 'package:app/features/estimates/shared/data/stores/saved_projects_store.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_projects_repository.dart';

class SavedProjectsRepositoryImpl implements SavedProjectsRepository {
  SavedProjectsRepositoryImpl(this._store);

  final SavedProjectsStore _store;

  @override
  void clearGlow() => _store.clearGlow();

  @override
  List<SavedProject> get currentProjects => _store.projectsListenable.value
      .map(
        (entry) => SavedProject(
          designId: entry.designId,
          title: entry.title,
          status: entry.status,
          windowsText: entry.windowsText,
        ),
      )
      .toList(growable: false);

  @override
  void saveProject({
    required String designId,
    required String title,
    String status = 'Open',
    String windowsText = '2 windows',
  }) {
    _store.saveProject(
      designId: designId,
      title: title,
      status: status,
      windowsText: windowsText,
    );
  }

  @override
  bool get showGlow => _store.projectsGlowListenable.value;
}
