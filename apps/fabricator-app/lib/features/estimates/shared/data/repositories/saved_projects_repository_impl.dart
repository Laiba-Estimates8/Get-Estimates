import 'package:app/features/estimates/shared/data/datasources/saved_projects_local_datasource.dart';
import 'package:app/features/estimates/shared/data/models/saved_project_model.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_projects_state.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_projects_repository.dart';

class SavedProjectsRepositoryImpl implements SavedProjectsRepository {
  SavedProjectsRepositoryImpl(this._localDataSource);

  final SavedProjectsLocalDataSource _localDataSource;

  @override
  Future<void> clearGlow() {
    return _localDataSource.clearGlow();
  }

  @override
  Future<SavedProjectsStateEntity> loadState() async {
    return (await _localDataSource.loadState()).toEntity();
  }

  @override
  Future<void> saveProject(SavedProject project, {bool triggerGlow = true}) {
    return _localDataSource.saveProject(
      SavedProjectModel.fromEntity(project),
      triggerGlow: triggerGlow,
    );
  }

  @override
  Stream<SavedProjectsStateEntity> watchState() {
    return _localDataSource.watchState().map((state) => state.toEntity());
  }
}
