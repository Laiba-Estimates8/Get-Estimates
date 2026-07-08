import 'dart:async';

import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/features/estimates/shared/application/usecases/clear_saved_projects_glow_usecase.dart';
import 'package:app/features/shell/application/usecases/watch_fabricator_shell_projects_usecase.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_project.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum FabricatorProjectFilter { accepted, pending, rejected }

@immutable
class FabricatorProjectsState {
  const FabricatorProjectsState({
    required this.loading,
    required this.snapshot,
    required this.filter,
    this.error,
  });

  const FabricatorProjectsState.initial()
    : loading = true,
      snapshot = const FabricatorShellProjectsSnapshot(),
      filter = FabricatorProjectFilter.pending,
      error = null;

  final bool loading;
  final FabricatorShellProjectsSnapshot snapshot;
  final FabricatorProjectFilter filter;
  final String? error;

  List<FabricatorShellProject> get projects => snapshot.projects
      .where((project) => matchesFilter(project, filter))
      .toList(growable: false);

  List<FabricatorShellProject> get activeProjects => snapshot.projects
      .where(
        (project) => matchesFilter(project, FabricatorProjectFilter.accepted),
      )
      .toList(growable: false);

  String get currentUserId => snapshot.currentUserId;

  FabricatorProjectsState copyWith({
    bool? loading,
    FabricatorShellProjectsSnapshot? snapshot,
    FabricatorProjectFilter? filter,
    String? error,
    bool clearError = false,
  }) {
    return FabricatorProjectsState(
      loading: loading ?? this.loading,
      snapshot: snapshot ?? this.snapshot,
      filter: filter ?? this.filter,
      error: clearError ? null : error ?? this.error,
    );
  }

  static bool matchesFilter(
    FabricatorShellProject project,
    FabricatorProjectFilter filter,
  ) {
    final status = project.status.trim().toLowerCase();
    if (status.contains('accepted') || status.contains('active')) {
      return filter == FabricatorProjectFilter.accepted;
    }
    if (status.contains('rejected')) {
      return filter == FabricatorProjectFilter.rejected;
    }
    if (status.contains('pending') || status.contains('open')) {
      return filter == FabricatorProjectFilter.pending;
    }
    if (status.contains('close') || status.contains('closed')) {
      return filter == FabricatorProjectFilter.rejected;
    }
    return filter == FabricatorProjectFilter.pending;
  }
}

class FabricatorProjectsCubit extends Cubit<FabricatorProjectsState> {
  FabricatorProjectsCubit(this._watchProjects, this._clearSavedProjectsGlow)
    : super(const FabricatorProjectsState.initial());

  final WatchFabricatorShellProjectsUseCase _watchProjects;
  final ClearSavedProjectsGlowUseCase _clearSavedProjectsGlow;
  StreamSubscription<FabricatorShellProjectsSnapshot>? _subscription;

  Future<void> start() async {
    await _subscription?.cancel();
    final traceId = FabricatorLogger.ensureTraceId('shell-projects');
    FabricatorLogger.info('cubit_watch_start', <String, Object?>{
      'traceId': traceId,
      'feature': 'shell_projects',
      'owner': runtimeType.toString(),
      'operation': 'start',
    });
    emit(state.copyWith(loading: true, clearError: true));
    _subscription = _watchProjects().listen(
      (snapshot) {
        final nextState = FabricatorProjectsState(
          loading: false,
          snapshot: snapshot,
          filter: state.filter,
          error: null,
        );
        FabricatorLogger.info('cubit_watch_result', <String, Object?>{
          'traceId': traceId,
          'feature': 'shell_projects',
          'owner': runtimeType.toString(),
          'status': nextState.projects.isEmpty ? 'empty' : 'ready',
          'projectCount': nextState.projects.length,
          'activeProjectCount': nextState.activeProjects.length,
          'filter': nextState.filter.name,
          'hasCurrentUserId': nextState.currentUserId.isNotEmpty,
        });
        emit(
          state.copyWith(loading: false, snapshot: snapshot, clearError: true),
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        FabricatorLogger.error('cubit_watch_error', <String, Object?>{
          'traceId': traceId,
          'feature': 'shell_projects',
          'owner': runtimeType.toString(),
          'errorType': error.runtimeType.toString(),
          'error': '$error',
        });
        emit(state.copyWith(loading: false, error: '$error'));
      },
    );
  }

  Future<void> clearProjectGlow() {
    return _clearSavedProjectsGlow();
  }

  void setFilter(FabricatorProjectFilter filter) {
    if (filter == state.filter) {
      return;
    }
    FabricatorLogger.uiAction(
      'shell_projects_filter_selected',
      <String, Object?>{
        'traceId': FabricatorLogger.activeTraceId,
        'feature': 'shell_projects',
        'fromFilter': state.filter.name,
        'toFilter': filter.name,
        'visibleProjectCount': state.projects.length,
      },
    );
    emit(state.copyWith(filter: filter));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
