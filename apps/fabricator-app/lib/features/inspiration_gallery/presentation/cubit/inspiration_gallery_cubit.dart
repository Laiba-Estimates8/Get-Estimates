import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_gallery_route_context_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_gallery_view_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_details_route_args_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/toggle_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_filters.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_wishlist_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class InspirationGalleryState {
  const InspirationGalleryState({
    required this.loading,
    required this.error,
    required this.items,
    required this.availableFilters,
    required this.filters,
    required this.wishlist,
    required this.routeContext,
    required this.routePayload,
    required this.visibleItems,
    required this.displayFilters,
    required this.isDirectFromHomeGallery,
  });

  const InspirationGalleryState.initial()
    : loading = true,
      error = '',
      items = const <InspirationGalleryItem>[],
      availableFilters = const <String>['All'],
      filters = const InspirationGalleryFilters(),
      wishlist = const InspirationWishlistState(),
      routeContext = const InspirationGalleryRouteContext(),
      routePayload = const InspirationGalleryRoutePayload(),
      visibleItems = const <InspirationGalleryItem>[],
      displayFilters = const <String>['All'],
      isDirectFromHomeGallery = true;

  final bool loading;
  final String error;
  final List<InspirationGalleryItem> items;
  final List<String> availableFilters;
  final InspirationGalleryFilters filters;
  final InspirationWishlistState wishlist;
  final InspirationGalleryRouteContext routeContext;
  final InspirationGalleryRoutePayload routePayload;
  final List<InspirationGalleryItem> visibleItems;
  final List<String> displayFilters;
  final bool isDirectFromHomeGallery;

  InspirationGalleryState copyWith({
    bool? loading,
    String? error,
    List<InspirationGalleryItem>? items,
    List<String>? availableFilters,
    InspirationGalleryFilters? filters,
    InspirationWishlistState? wishlist,
    InspirationGalleryRouteContext? routeContext,
    InspirationGalleryRoutePayload? routePayload,
    List<InspirationGalleryItem>? visibleItems,
    List<String>? displayFilters,
    bool? isDirectFromHomeGallery,
  }) {
    return InspirationGalleryState(
      loading: loading ?? this.loading,
      error: error ?? this.error,
      items: items ?? this.items,
      availableFilters: availableFilters ?? this.availableFilters,
      filters: filters ?? this.filters,
      wishlist: wishlist ?? this.wishlist,
      routeContext: routeContext ?? this.routeContext,
      routePayload: routePayload ?? this.routePayload,
      visibleItems: visibleItems ?? this.visibleItems,
      displayFilters: displayFilters ?? this.displayFilters,
      isDirectFromHomeGallery:
          isDirectFromHomeGallery ?? this.isDirectFromHomeGallery,
    );
  }
}

class InspirationGalleryCubit extends Cubit<InspirationGalleryState> {
  InspirationGalleryCubit(
    this._buildRouteContext,
    this._buildGalleryView,
    this._buildProductRouteArgs,
    this._loadGallery,
    this._watchWishlist,
    this._toggleWishlist,
  ) : super(const InspirationGalleryState.initial());

  final BuildInspirationGalleryRouteContextUseCase _buildRouteContext;
  final BuildInspirationGalleryViewUseCase _buildGalleryView;
  final BuildInspirationProductDetailsRouteArgsUseCase _buildProductRouteArgs;
  final LoadInspirationGalleryUseCase _loadGallery;
  final WatchInspirationWishlistUseCase _watchWishlist;
  final ToggleInspirationWishlistUseCase _toggleWishlist;

  StreamSubscription<InspirationWishlistState>? _wishlistSubscription;

  Future<void> initialize(InspirationGalleryRoutePayload routePayload) async {
    final routeContext = _buildRouteContext(routePayload);
    await _wishlistSubscription?.cancel();
    _wishlistSubscription = _watchWishlist().listen((wishlist) {
      emit(state.copyWith(wishlist: wishlist));
    });
    _emitWithDerivedView(
      state.copyWith(
        loading: true,
        error: '',
        routeContext: routeContext,
        routePayload: routePayload,
      ),
    );
    final result = await _loadGallery();
    result.when(
      success: (items) {
        final filters = _buildPresetFilters(routeContext);
        _emitWithDerivedView(
          state.copyWith(
            loading: false,
            error: '',
            items: items,
            availableFilters: _buildAvailableFilters(items),
            filters: filters,
            routeContext: routeContext,
          ),
        );
      },
      failure: (failure) {
        _emitWithDerivedView(
          state.copyWith(
            loading: false,
            error: _messageForFailure(failure),
            routeContext: routeContext,
          ),
        );
      },
    );
  }

  void updateSearchQuery(String value) {
    _emitWithDerivedView(
      state.copyWith(filters: state.filters.copyWith(searchQuery: value)),
    );
  }

  void selectQuickFilter(String filter) {
    _emitWithDerivedView(
      state.copyWith(filters: state.filters.copyWith(activeFilter: filter)),
    );
  }

  void clearQuickFilter() {
    _emitWithDerivedView(
      state.copyWith(filters: state.filters.copyWith(activeFilter: 'All')),
    );
  }

  void applyAdvancedFilters({
    required String categoryId,
    required String subCategoryId,
    required Set<String> selectedTags,
  }) {
    _emitWithDerivedView(
      state.copyWith(
        filters: state.filters.copyWith(
          categoryId: categoryId,
          subCategoryId: subCategoryId,
          selectedTags: selectedTags,
          activeFilter: 'All',
        ),
      ),
    );
  }

  void removeAdvancedFilter({
    required String categoryId,
    required String subCategoryId,
    required Set<String> selectedTags,
  }) {
    _emitWithDerivedView(
      state.copyWith(
        filters: state.filters.copyWith(
          categoryId: categoryId,
          subCategoryId: subCategoryId,
          selectedTags: selectedTags,
        ),
      ),
    );
  }

  Future<void> toggleWishlist({
    required String designId,
    required String title,
  }) async {
    final result = await _toggleWishlist(designId: designId, title: title);
    result.when(
      success: (wishlist) => emit(state.copyWith(wishlist: wishlist)),
      failure: (_) {},
    );
  }

  InspirationProductDetailsRoutePayload buildProductRouteArguments(
    InspirationGalleryItem item,
  ) {
    return _buildProductRouteArgs(
      item: item,
      routePayload: state.routePayload,
      routeContext: state.routeContext,
    );
  }

  InspirationGalleryFilters _buildPresetFilters(
    InspirationGalleryRouteContext routeContext,
  ) {
    final selectedTags = <String>{};
    var categoryId = '';
    var subCategoryId = '';
    final materialFamily = _windowMaterialFamily(
      routeContext.windowMaterialType,
    );

    if (routeContext.flowKind == 'windowEstimate' ||
        routeContext.windowEstimatesPresent) {
      categoryId = 'windows';
      if (materialFamily == 'aluminum') selectedTags.add('Aluminum');
      if (materialFamily == 'upvc') selectedTags.add('UPVC');
    } else if (routeContext.flowKind == 'safetyGrills') {
      categoryId = 'railings_grills';
      if (routeContext.railingsGrillsLine.isNotEmpty) {
        subCategoryId = routeContext.railingsGrillsLine;
      }
    } else if (routeContext.flowKind == 'mainGate' ||
        routeContext.flowKind == 'entranceDoor' ||
        routeContext.flowKind == 'roomDoor') {
      categoryId = 'doors_gate';
      subCategoryId = switch (routeContext.flowKind) {
        'mainGate' => 'main_gate',
        'entranceDoor' => 'entrance_door',
        'roomDoor' => 'room_door',
        _ => '',
      };
    } else if (routeContext.flowKind == 'aluminumPanel') {
      categoryId = 'wardrobe_panels';
    } else if (routeContext.flowKind == 'kitchenWardrobe' ||
        routeContext.flowKind == 'clothingWardrobe') {
      categoryId = 'wardrobe_panels';
      if (routeContext.flowLabel.isNotEmpty) {
        selectedTags.add(routeContext.flowLabel);
      }
    } else if (routeContext.flowKind == 'spaceDesigner') {
      categoryId = 'space_designer';
      if (routeContext.flowLabel.isNotEmpty) {
        selectedTags.add(routeContext.flowLabel);
      }
    }

    return InspirationGalleryFilters(
      categoryId: categoryId,
      subCategoryId: subCategoryId,
      selectedTags: selectedTags,
    );
  }

  List<String> _buildAvailableFilters(List<InspirationGalleryItem> items) {
    final tagSet = <String>{};
    for (final item in items) {
      for (final tag in item.allTags) {
        if (isInspirationUserVisibleTag(tag)) tagSet.add(tag);
      }
      if (isInspirationUserVisibleTag(item.tag)) tagSet.add(item.tag);
    }
    final available = tagSet.toList()..sort();
    return <String>['All', ...available];
  }

  String? _windowMaterialFamily(String materialType) {
    final value = materialType.trim().toUpperCase();
    if (value.isEmpty) return null;
    if (value.contains('UPVC') ||
        value.contains('PVC-U') ||
        value.contains('PVCU')) {
      return 'upvc';
    }
    if (value.contains('ALUM')) return 'aluminum';
    return null;
  }

  String _messageForFailure(Failure failure) {
    if (failure is PermissionFailure) return failure.message;
    return failure.message;
  }

  void _emitWithDerivedView(InspirationGalleryState nextState) {
    final view = _buildGalleryView(
      items: nextState.items,
      availableFilters: nextState.availableFilters,
      filters: nextState.filters,
      routeContext: nextState.routeContext,
    );
    emit(
      nextState.copyWith(
        visibleItems: view.visibleItems,
        displayFilters: view.displayFilters,
        isDirectFromHomeGallery: view.isDirectFromHomeGallery,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _wishlistSubscription?.cancel();
    return super.close();
  }
}
