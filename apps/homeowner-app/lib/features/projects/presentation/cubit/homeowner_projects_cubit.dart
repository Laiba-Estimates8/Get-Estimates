import 'dart:async';

import 'package:app/features/projects/application/usecases/load_homeowner_projects_usecase.dart';
import 'package:app/features/projects/application/usecases/watch_homeowner_projects_usecase.dart';
import 'package:app/features/projects/domain/entities/homeowner_project.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class HomeownerProjectsState {
  const HomeownerProjectsState({
    this.loading = true,
    this.error = '',
    this.projects = const <HomeownerProject>[],
  });

  final bool loading;
  final String error;
  final List<HomeownerProject> projects;

  HomeownerProjectsState copyWith({
    bool? loading,
    String? error,
    List<HomeownerProject>? projects,
  }) {
    return HomeownerProjectsState(
      loading: loading ?? this.loading,
      error: error ?? this.error,
      projects: projects ?? this.projects,
    );
  }
}

class HomeownerProjectsCubit extends Cubit<HomeownerProjectsState> {
  HomeownerProjectsCubit(this._watchProjects, this._loadProjects)
    : super(const HomeownerProjectsState());

  final WatchHomeownerProjectsUseCase _watchProjects;
  final LoadHomeownerProjectsUseCase _loadProjects;
  StreamSubscription<List<HomeownerProject>>? _subscription;

  Future<void> start(String homeownerId) async {
    await _subscription?.cancel();
    emit(state.copyWith(loading: true, error: ''));
    try {
      final initialProjects = await _loadProjects(homeownerId);
      emit(
        state.copyWith(loading: false, error: '', projects: initialProjects),
      );
    } catch (error) {
      emit(state.copyWith(loading: false, error: '$error'));
    }
    _subscription = _watchProjects(homeownerId).listen(
      (projects) {
        emit(state.copyWith(loading: false, error: '', projects: projects));
      },
      onError: (Object error, StackTrace stackTrace) {
        emit(state.copyWith(loading: false, error: '$error'));
      },
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
