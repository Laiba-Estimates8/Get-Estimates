import 'dart:async';
import 'package:get_estimates_media/get_estimates_media.dart'
    show isCarouselThumbnailUri;
import '../../application/usecases/load_carousel_product_usecase.dart';
import '../support/carousel_product_route_data.dart';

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
    this.loadingProduct = false,
    this.productLoadFailed = false,
  });

  final InspirationProductDetails? details;
  final InspirationWishlistState wishlist;
  final bool loadingProduct;
  final bool productLoadFailed;

  InspirationProductDetailsState copyWith({
    InspirationProductDetails? details,
    InspirationWishlistState? wishlist,
    bool? loadingProduct,
    bool? productLoadFailed,
  }) {
    return InspirationProductDetailsState(
      details: details ?? this.details,
      wishlist: wishlist ?? this.wishlist,
      loadingProduct: loadingProduct ?? this.loadingProduct,
      productLoadFailed: productLoadFailed ?? this.productLoadFailed,
    );
  }
}

class InspirationProductDetailsCubit
    extends Cubit<InspirationProductDetailsState> {
  InspirationProductDetailsCubit(
    this._buildDetails,
    this._buildSelectionAction,
    this._watchWishlist,
    this._toggleWishlist, {
    LoadCarouselProductUseCase? loadCarouselProduct,
  }) : _loadCarouselProduct = loadCarouselProduct,
       super(const InspirationProductDetailsState());

  final LoadCarouselProductUseCase? _loadCarouselProduct;
  int _generation = 0;
  InspirationProductDetailsRoutePayload? _lastPayload;
  String get sourceDesignId => _lastPayload?.designId ?? '';

  final BuildInspirationProductDetailsUseCase _buildDetails;
  final BuildInspirationProductSelectionActionUseCase _buildSelectionAction;
  final WatchInspirationWishlistUseCase _watchWishlist;
  final ToggleInspirationWishlistUseCase _toggleWishlist;

  StreamSubscription<InspirationWishlistState>? _wishlistSubscription;

  Future<void> initialize(InspirationProductDetailsRoutePayload payload) async {
    final generation = ++_generation;
    _lastPayload = payload;
    await _wishlistSubscription?.cancel();
    if (isClosed || generation != _generation) return;
    _wishlistSubscription = _watchWishlist().listen((wishlist) {
      if (!isClosed) emit(state.copyWith(wishlist: wishlist));
    });
    final hydrate =
        isCarouselThumbnailUri(payload.previewImageUrl ?? '') ||
        ((payload.previewImageUrl ?? '').isEmpty &&
            (payload.designId.startsWith('gallery_') ||
                payload.designId.startsWith('product_')));
    emit(
      state.copyWith(
        details: _buildDetails(payload),
        loadingProduct: hydrate,
        productLoadFailed: false,
      ),
    );
    if (!hydrate) return;
    try {
      final load = _loadCarouselProduct;
      if (load == null) throw StateError('Carousel product loader unavailable');
      final product = await load(payload.designId);
      if (isClosed || generation != _generation) return;
      final resolved = InspirationProductDetailsRoutePayload.fromObject({
        ...payload.toArgumentsMap(),
        ...carouselProductRouteData(product),
      });
      emit(
        state.copyWith(details: _buildDetails(resolved), loadingProduct: false),
      );
    } catch (_) {
      if (!isClosed && generation == _generation) {
        emit(state.copyWith(loadingProduct: false, productLoadFailed: true));
      }
    }
  }

  Future<void> retryProduct() async {
    if (_lastPayload != null) await initialize(_lastPayload!);
  }

  Future<void> toggleWishlist() async {
    final details = state.details;
    if (details == null || state.loadingProduct || state.productLoadFailed) {
      return;
    }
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
