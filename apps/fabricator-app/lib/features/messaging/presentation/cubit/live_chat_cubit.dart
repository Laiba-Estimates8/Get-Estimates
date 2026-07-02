import 'dart:async';

import 'package:app/core/result/result.dart';
import 'package:app/features/messaging/application/usecases/send_support_message_usecase.dart';
import 'package:app/features/messaging/application/usecases/watch_support_chat_usecase.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class LiveChatState {
  const LiveChatState({
    required this.loading,
    required this.sending,
    required this.snapshot,
    this.error,
  });

  const LiveChatState.initial()
    : loading = true,
      sending = false,
      snapshot = const SupportChatSnapshot(
        availability: MessagingAvailability.requiresSignIn,
        currentUserId: '',
        title: 'Support',
        messages: [],
      ),
      error = null;

  final bool loading;
  final bool sending;
  final SupportChatSnapshot snapshot;
  final String? error;

  LiveChatState copyWith({
    bool? loading,
    bool? sending,
    SupportChatSnapshot? snapshot,
    String? error,
    bool clearError = false,
  }) {
    return LiveChatState(
      loading: loading ?? this.loading,
      sending: sending ?? this.sending,
      snapshot: snapshot ?? this.snapshot,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class LiveChatCubit extends Cubit<LiveChatState> {
  LiveChatCubit(this._watchSupportChat, this._sendSupportMessage)
    : super(const LiveChatState.initial());

  final WatchSupportChatUseCase _watchSupportChat;
  final SendSupportMessageUseCase _sendSupportMessage;

  StreamSubscription<Result<SupportChatSnapshot>>? _subscription;

  Future<void> start() async {
    await _subscription?.cancel();
    emit(state.copyWith(loading: true, clearError: true));
    _subscription = _watchSupportChat().listen((result) {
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

  Future<void> send(String text) async {
    emit(state.copyWith(sending: true, clearError: true));
    final result = await _sendSupportMessage(text);
    result.when(
      success: (_) {
        emit(state.copyWith(sending: false, clearError: true));
      },
      failure: (failure) {
        emit(state.copyWith(sending: false, error: failure.message));
      },
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
