import 'dart:async';

import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_details_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_selection_action_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/toggle_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_product_details.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_wishlist_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class InspirationProductDetailsState {
  const InspirationProductDetailsState({
    this.details,
    this.wishlist = const InspirationWishlistState(),
  });

  final InspirationProductDetails? details;
  final InspirationWishlistState wishlist;

  InspirationProductDetailsState copyWith({
    InspirationProductDetails? details,
    InspirationWishlistState? wishlist,
  }) {
    return InspirationProductDetailsState(
      details: details ?? this.details,
      wishlist: wishlist ?? this.wishlist,
    );
  }
}

class InspirationProductDetailsCubit
    extends Cubit<InspirationProductDetailsState> {
  InspirationProductDetailsCubit(
    this._buildDetails,
    this._buildSelectionAction,
    this._watchWishlist,
    this._toggleWishlist,
  ) : super(const InspirationProductDetailsState());

  final BuildInspirationProductDetailsUseCase _buildDetails;
  final BuildInspirationProductSelectionActionUseCase _buildSelectionAction;
  final WatchInspirationWishlistUseCase _watchWishlist;
  final ToggleInspirationWishlistUseCase _toggleWishlist;

  StreamSubscription<InspirationWishlistState>? _wishlistSubscription;

  Future<void> initialize(InspirationProductDetailsRoutePayload payload) async {
    await _wishlistSubscription?.cancel();
    _wishlistSubscription = _watchWishlist().listen((wishlist) {
      emit(state.copyWith(wishlist: wishlist));
    });
    emit(state.copyWith(details: _buildDetails(payload)));
  }

  Future<void> toggleWishlist() async {
    final details = state.details;
    if (details == null) return;
    final result = await _toggleWishlist(
      designId: details.designId,
      title: details.title,
    );
    result.when(
      success: (wishlist) => emit(state.copyWith(wishlist: wishlist)),
      failure: (_) {},
    );
  }

  InspirationProductSelectionAction? buildSelectionAction() {
    final details = state.details;
    if (details == null) return null;
    return _buildSelectionAction(details);
  }

  @override
  Future<void> close() async {
    await _wishlistSubscription?.cancel();
    return super.close();
  }
}
