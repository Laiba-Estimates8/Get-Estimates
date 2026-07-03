import 'dart:async';

import 'package:app/features/estimates/shared/application/usecases/clear_saved_projects_glow_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_saved_project_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/watch_saved_projects_state_usecase.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_projects_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class SavedProjectsCubitState {
  const SavedProjectsCubitState({
    this.loading = true,
    this.savedState = const SavedProjectsStateEntity(),
    this.error,
  });

  final bool loading;
  final SavedProjectsStateEntity savedState;
  final String? error;

  List<SavedProject> get projects => savedState.projects;
  bool get showGlow => savedState.showGlow;

  SavedProjectsCubitState copyWith({
    bool? loading,
    SavedProjectsStateEntity? savedState,
    String? error,
    bool clearError = false,
  }) {
    return SavedProjectsCubitState(
      loading: loading ?? this.loading,
      savedState: savedState ?? this.savedState,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class SavedProjectsCubit extends Cubit<SavedProjectsCubitState> {
  SavedProjectsCubit(this._watchState, this._saveProject, this._clearGlow)
    : super(const SavedProjectsCubitState()) {
    _subscription = _watchState().listen(
      (savedState) {
        emit(
          state.copyWith(
            loading: false,
            savedState: savedState,
            clearError: true,
          ),
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        emit(state.copyWith(loading: false, error: '$error'));
      },
    );
  }

  final WatchSavedProjectsStateUseCase _watchState;
  final SaveSavedProjectUseCase _saveProject;
  final ClearSavedProjectsGlowUseCase _clearGlow;

  late final StreamSubscription<SavedProjectsStateEntity> _subscription;

  Future<void> saveProject(SavedProject project, {bool triggerGlow = true}) {
    return _saveProject(project, triggerGlow: triggerGlow);
  }

  Future<void> clearGlow() {
    return _clearGlow();
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
