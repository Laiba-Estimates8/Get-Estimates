import 'dart:async';

import 'package:app/features/past_projects/application/usecases/load_fabricator_past_project_usecase.dart';
import 'package:app/features/past_projects/application/usecases/reorder_fabricator_past_projects_usecase.dart';
import 'package:app/features/past_projects/application/usecases/save_fabricator_past_project_usecase.dart';
import 'package:app/features/past_projects/application/usecases/watch_fabricator_past_projects_usecase.dart';
import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class FabricatorPastProjectsState {
  const FabricatorPastProjectsState({
    required this.loading,
    required this.saving,
    required this.projects,
    this.error,
  });

  const FabricatorPastProjectsState.initial()
    : loading = true,
      saving = false,
      projects = const <FabricatorPastProject>[],
      error = null;

  final bool loading;
  final bool saving;
  final List<FabricatorPastProject> projects;
  final String? error;

  FabricatorPastProjectsState copyWith({
    bool? loading,
    bool? saving,
    List<FabricatorPastProject>? projects,
    String? error,
    bool clearError = false,
  }) {
    return FabricatorPastProjectsState(
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      projects: projects ?? this.projects,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class FabricatorPastProjectsCubit extends Cubit<FabricatorPastProjectsState> {
  FabricatorPastProjectsCubit(
    this._watchProjects,
    this._loadProject,
    this._saveProject,
    this._reorderProjects,
  ) : super(const FabricatorPastProjectsState.initial());

  final WatchFabricatorPastProjectsUseCase _watchProjects;
  final LoadFabricatorPastProjectUseCase _loadProject;
  final SaveFabricatorPastProjectUseCase _saveProject;
  final ReorderFabricatorPastProjectsUseCase _reorderProjects;

  StreamSubscription<List<FabricatorPastProject>>? _subscription;

  void initialize() {
    _subscription ??= _watchProjects().listen(
      (projects) {
        emit(
          state.copyWith(
            loading: false,
            saving: false,
            projects: projects,
            clearError: true,
          ),
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        emit(
          state.copyWith(
            loading: false,
            saving: false,
            error: 'Failed to load past projects.',
          ),
        );
      },
    );
  }

  Future<FabricatorPastProject?> loadProject(String projectId) {
    return _loadProject(projectId);
  }

  Future<bool> saveProject(FabricatorPastProject project) async {
    emit(state.copyWith(saving: true, clearError: true));
    try {
      await _saveProject(project);
      emit(state.copyWith(saving: false, clearError: true));
      return true;
    } catch (_) {
      emit(
        state.copyWith(saving: false, error: 'Failed to save past project.'),
      );
      return false;
    }
  }

  Future<void> reorderProjects(List<String> orderedIds) async {
    try {
      await _reorderProjects(orderedIds);
    } catch (_) {
      emit(state.copyWith(error: 'Failed to reorder past projects.'));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
