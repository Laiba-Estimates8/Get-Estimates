import 'dart:async';

import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/usecases/load_bid_chat_access_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/send_bid_chat_message_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/watch_bid_chat_messages_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class BidChatState {
  const BidChatState({
    required this.loading,
    required this.sending,
    required this.access,
    required this.messages,
    this.error,
  });

  const BidChatState.initial()
    : loading = true,
      sending = false,
      access = null,
      messages = const [],
      error = null;

  final bool loading;
  final bool sending;
  final FabricatorBidChatAccess? access;
  final List<BidChatMessage> messages;
  final String? error;

  bool get canChat => access?.isAvailable ?? false;

  BidChatState copyWith({
    bool? loading,
    bool? sending,
    FabricatorBidChatAccess? access,
    List<BidChatMessage>? messages,
    String? error,
    bool clearError = false,
  }) {
    return BidChatState(
      loading: loading ?? this.loading,
      sending: sending ?? this.sending,
      access: access ?? this.access,
      messages: messages ?? this.messages,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class BidChatCubit extends Cubit<BidChatState> {
  BidChatCubit(
    this._loadBidChatAccess,
    this._watchBidChatMessages,
    this._sendBidChatMessage,
  ) : super(const BidChatState.initial());

  final LoadBidChatAccessUseCase _loadBidChatAccess;
  final WatchBidChatMessagesUseCase _watchBidChatMessages;
  final SendBidChatMessageUseCase _sendBidChatMessage;

  StreamSubscription<List<BidChatMessage>>? _messagesSubscription;

  Future<void> initialize({
    required String bidProjectId,
    required String vendorId,
    required String peerTitle,
  }) async {
    await _messagesSubscription?.cancel();
    emit(state.copyWith(loading: true, messages: const [], clearError: true));
    try {
      final access = await _loadBidChatAccess(
        bidProjectId: bidProjectId,
        vendorId: vendorId,
        peerTitle: peerTitle,
      );
      emit(
        state.copyWith(
          loading: !access.isAvailable,
          access: access,
          clearError: true,
        ),
      );
      if (!access.isAvailable) {
        emit(state.copyWith(loading: false));
        return;
      }
      _messagesSubscription =
          _watchBidChatMessages(
            bidProjectId: access.bidProjectId,
            vendorId: access.vendorId,
          ).listen(
            (messages) {
              emit(
                state.copyWith(
                  loading: false,
                  messages: messages,
                  clearError: true,
                ),
              );
            },
            onError: (Object error, StackTrace stackTrace) {
              emit(state.copyWith(loading: false, error: '$error'));
            },
          );
    } catch (error) {
      emit(state.copyWith(loading: false, error: '$error'));
    }
  }

  Future<void> send(String text) async {
    final trimmed = text.trim();
    final access = state.access;
    if (trimmed.isEmpty || access == null || !access.isAvailable) {
      return;
    }
    emit(state.copyWith(sending: true, clearError: true));
    try {
      await _sendBidChatMessage(
        bidProjectId: access.bidProjectId,
        vendorId: access.vendorId,
        text: trimmed,
      );
      emit(state.copyWith(sending: false, clearError: true));
    } catch (error) {
      emit(state.copyWith(sending: false, error: '$error'));
    }
  }

  @override
  Future<void> close() async {
    await _messagesSubscription?.cancel();
    return super.close();
  }
}
