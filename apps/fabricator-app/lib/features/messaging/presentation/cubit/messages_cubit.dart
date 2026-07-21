import 'dart:async';

import 'package:app/core/result/result.dart';
import 'package:app/features/messaging/application/usecases/watch_messages_inbox_usecase.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class MessagesState {
  const MessagesState({
    required this.loading,
    required this.snapshot,
    this.error,
  });

  const MessagesState.initial()
    : loading = true,
      snapshot = const MessagesInboxSnapshot(
        availability: MessagingAvailability.requiresSignIn,
        currentUserId: '',
        threads: [],
      ),
      error = null;

  final bool loading;
  final MessagesInboxSnapshot snapshot;
  final String? error;

  MessagesState copyWith({
    bool? loading,
    MessagesInboxSnapshot? snapshot,
    String? error,
    bool clearError = false,
  }) {
    return MessagesState(
      loading: loading ?? this.loading,
      snapshot: snapshot ?? this.snapshot,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class MessagesCubit extends Cubit<MessagesState> {
  MessagesCubit(this._watchMessagesInbox)
    : super(const MessagesState.initial());

  final WatchMessagesInboxUseCase _watchMessagesInbox;

  StreamSubscription<Result<MessagesInboxSnapshot>>? _subscription;

  Future<void> start() async {
    await _subscription?.cancel();
    emit(state.copyWith(loading: true, clearError: true));
    _subscription = _watchMessagesInbox().listen((result) {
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
