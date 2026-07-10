import 'dart:async';

import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/usecases/accept_bid_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/reject_bid_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/watch_bid_project_view_usecase.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class HomeownerBidProjectBidsState {
  const HomeownerBidProjectBidsState({
    required this.loading,
    required this.mutating,
    this.view,
    this.error,
    this.flashMessage,
  });

  const HomeownerBidProjectBidsState.initial()
    : loading = true,
      mutating = false,
      view = null,
      error = null,
      flashMessage = null;

  final bool loading;
  final bool mutating;
  final HomeownerBidProjectView? view;
  final String? error;
  final String? flashMessage;

  HomeownerBidProjectBidsState copyWith({
    bool? loading,
    bool? mutating,
    HomeownerBidProjectView? view,
    String? error,
    String? flashMessage,
    bool clearError = false,
    bool clearFlash = false,
  }) {
    return HomeownerBidProjectBidsState(
      loading: loading ?? this.loading,
      mutating: mutating ?? this.mutating,
      view: view ?? this.view,
      error: clearError ? null : error ?? this.error,
      flashMessage: clearFlash ? null : flashMessage ?? this.flashMessage,
    );
  }
}

class HomeownerBidProjectBidsCubit extends Cubit<HomeownerBidProjectBidsState> {
  HomeownerBidProjectBidsCubit(
    this._watchBidProjectView,
    this._acceptBid,
    this._rejectBid,
  ) : super(const HomeownerBidProjectBidsState.initial());

  final WatchBidProjectViewUseCase _watchBidProjectView;
  final AcceptBidUseCase _acceptBid;
  final RejectBidUseCase _rejectBid;

  StreamSubscription<HomeownerBidProjectView?>? _subscription;

  void start(String bidProjectId) {
    _subscription?.cancel();
    emit(state.copyWith(loading: true, clearError: true, clearFlash: true));
    _subscription = _watchBidProjectView(bidProjectId).listen(
      (view) {
        emit(state.copyWith(loading: false, view: view, clearError: true));
      },
      onError: (Object error, StackTrace stackTrace) {
        emit(state.copyWith(loading: false, error: '$error'));
      },
    );
  }

  Future<void> acceptBid({
    required String bidProjectId,
    required HomeownerBidResponse response,
  }) async {
    emit(state.copyWith(mutating: true, clearError: true, clearFlash: true));
    try {
      await _acceptBid(bidProjectId: bidProjectId, response: response);
      emit(
        state.copyWith(
          mutating: false,
          flashMessage: 'Bid accepted. This listing is now closed.',
        ),
      );
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'ui_action_error',
        <String, Object?>{
          'feature': 'bid_projects',
          'route': 'homeowner_project_bids',
          'action': 'acceptBid',
          'bidProjectId': bidProjectId,
          'responseDocId': response.responseDocId,
          'vendorId': response.vendorId,
          'traceId': HomeownerLogger.activeTraceId,
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(mutating: false, error: '$error'));
    }
  }

  Future<void> rejectBid({
    required String bidProjectId,
    required HomeownerBidResponse response,
  }) async {
    emit(state.copyWith(mutating: true, clearError: true, clearFlash: true));
    try {
      await _rejectBid(bidProjectId: bidProjectId, response: response);
      emit(
        state.copyWith(
          mutating: false,
          flashMessage:
              'Bid rejected. You can continue reviewing other proposals.',
        ),
      );
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'ui_action_error',
        <String, Object?>{
          'feature': 'bid_projects',
          'route': 'homeowner_project_bids',
          'action': 'rejectBid',
          'bidProjectId': bidProjectId,
          'responseDocId': response.responseDocId,
          'vendorId': response.vendorId,
          'traceId': HomeownerLogger.activeTraceId,
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(mutating: false, error: '$error'));
    }
  }

  void clearTransientMessages() {
    emit(state.copyWith(clearError: true, clearFlash: true));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
