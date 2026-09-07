import 'dart:async';

import 'package:app/core/result/result.dart';
import 'package:app/features/notifications/application/usecases/mark_notification_read_usecase.dart';
import 'package:app/features/notifications/application/usecases/watch_notifications_usecase.dart';
import 'package:app/features/notifications/domain/entities/notifications_snapshot.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class NotificationsState {
  const NotificationsState({
    required this.loading,
    required this.snapshot,
    this.error,
  });

  const NotificationsState.initial()
    : loading = true,
      snapshot = const NotificationsSnapshot.requiresSignIn(),
      error = null;

  final bool loading;
  final NotificationsSnapshot snapshot;
  final String? error;

  NotificationsState copyWith({
    bool? loading,
    NotificationsSnapshot? snapshot,
    String? error,
    bool clearError = false,
  }) {
    return NotificationsState(
      loading: loading ?? this.loading,
      snapshot: snapshot ?? this.snapshot,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._watchNotificationsUseCase, this._markReadUseCase)
    : super(const NotificationsState.initial());

  final WatchNotificationsUseCase _watchNotificationsUseCase;
  final MarkNotificationReadUseCase _markReadUseCase;

  Future<void> markRead(String id) async {
    final result = await _markReadUseCase(id);
    if (isClosed) return;
    result.when(
      success: (_) {},
      failure: (failure) {
        emit(state.copyWith(error: failure.message));
      },
    );
  }

  StreamSubscription<Result<NotificationsSnapshot>>? _subscription;

  Future<void> start() async {
    await _subscription?.cancel();
    emit(state.copyWith(loading: true, clearError: true));
    _subscription = _watchNotificationsUseCase().listen((result) {
      result.when(
        success: (snapshot) {
          emit(
            state.copyWith(
              loading: false,
              snapshot: snapshot,
              clearError: true,
            ),
          );
        },
        failure: (failure) {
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
