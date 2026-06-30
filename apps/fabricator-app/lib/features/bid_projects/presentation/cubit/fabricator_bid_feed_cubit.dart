import 'dart:async';

import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/usecases/watch_open_bid_listings_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class FabricatorBidFeedState {
  const FabricatorBidFeedState({
    required this.loading,
    required this.listings,
    this.error,
  });

  const FabricatorBidFeedState.initial()
    : loading = true,
      listings = const [],
      error = null;

  final bool loading;
  final List<FabricatorBidProjectListing> listings;
  final String? error;

  FabricatorBidFeedState copyWith({
    bool? loading,
    List<FabricatorBidProjectListing>? listings,
    String? error,
    bool clearError = false,
  }) {
    return FabricatorBidFeedState(
      loading: loading ?? this.loading,
      listings: listings ?? this.listings,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class FabricatorBidFeedCubit extends Cubit<FabricatorBidFeedState> {
  FabricatorBidFeedCubit(this._watchOpenBidListings)
    : super(const FabricatorBidFeedState.initial());

  final WatchOpenBidListingsUseCase _watchOpenBidListings;
  StreamSubscription<List<FabricatorBidProjectListing>>? _subscription;

  void start() {
    _subscription?.cancel();
    emit(state.copyWith(loading: true, clearError: true));
    _subscription = _watchOpenBidListings().listen(
      (listings) {
        emit(
          state.copyWith(
            loading: false,
            listings: listings,
            clearError: true,
          ),
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        emit(
          state.copyWith(
            loading: false,
            error: '$error',
          ),
        );
      },
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
