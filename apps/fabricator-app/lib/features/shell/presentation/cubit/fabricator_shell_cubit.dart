import 'dart:async';

import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/shell/application/usecases/watch_fabricator_shell_usecase.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_snapshot.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class FabricatorShellState {
  const FabricatorShellState({
    required this.loading,
    required this.snapshot,
    this.error,
  });

  const FabricatorShellState.initial()
    : loading = true,
      snapshot = const FabricatorShellSnapshot.signedOut(),
      error = null;

  final bool loading;
  final FabricatorShellSnapshot snapshot;
  final String? error;

  FabricatorShellState copyWith({
    bool? loading,
    FabricatorShellSnapshot? snapshot,
    String? error,
    bool clearError = false,
  }) {
    return FabricatorShellState(
      loading: loading ?? this.loading,
      snapshot: snapshot ?? this.snapshot,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class FabricatorShellCubit extends Cubit<FabricatorShellState> {
  FabricatorShellCubit(this._watchShellUseCase)
    : super(const FabricatorShellState.initial());

  final WatchFabricatorShellUseCase _watchShellUseCase;

  StreamSubscription<Result<FabricatorShellSnapshot>>? _subscription;

  Future<void> start() async {
    await _subscription?.cancel();
    final traceId = FabricatorLogger.ensureTraceId('shell');
    FabricatorLogger.info('cubit_watch_start', <String, Object?>{
      'traceId': traceId,
      'feature': 'shell',
      'owner': runtimeType.toString(),
      'operation': 'start',
    });
    emit(state.copyWith(loading: true, clearError: true));
    _subscription = _watchShellUseCase().listen((result) {
      result.when(
        success: (snapshot) {
          FabricatorLogger.info('cubit_watch_result', <String, Object?>{
            'traceId': traceId,
            'feature': 'shell',
            'owner': runtimeType.toString(),
            'status':
                snapshot.availability == FabricatorShellAvailability.available
                ? 'ready'
                : 'signedOut',
            'hasCurrentUserId': snapshot.currentUserId.isNotEmpty,
          });
          emit(
            state.copyWith(
              loading: false,
              snapshot: snapshot,
              clearError: true,
            ),
          );
        },
        failure: (failure) {
          FabricatorLogger.error('cubit_watch_error', <String, Object?>{
            'traceId': traceId,
            'feature': 'shell',
            'owner': runtimeType.toString(),
            'error': failure.message,
          });
          emit(state.copyWith(loading: false, error: failure.message));
        },
      );
    });
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
