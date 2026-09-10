import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_gallery_route_context_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_gallery_view_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_details_route_args_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/refresh_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/toggle_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_filters.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_wishlist_state.dart';
import 'package:app/features/inspiration_gallery/domain/support/fabricator_category_tag_contract.dart';
import 'package:app/features/inspiration_gallery/domain/support/fabricator_inspiration_category_tag_options.dart';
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
    this._toggleWishlist, {
    WatchInspirationGalleryUseCase? watchGallery,
    RefreshInspirationGalleryUseCase? refreshGallery,
  }) : _watchGallery = watchGallery,
       _refreshGallery = refreshGallery,
       super(const InspirationGalleryState.initial());

  final BuildInspirationGalleryRouteContextUseCase _buildRouteContext;
  final BuildInspirationGalleryViewUseCase _buildGalleryView;
  final BuildInspirationProductDetailsRouteArgsUseCase _buildProductRouteArgs;
  final LoadInspirationGalleryUseCase _loadGallery;
  final WatchInspirationGalleryUseCase? _watchGallery;
  final RefreshInspirationGalleryUseCase? _refreshGallery;
  final WatchInspirationWishlistUseCase _watchWishlist;
  final ToggleInspirationWishlistUseCase _toggleWishlist;

  StreamSubscription<InspirationWishlistState>? _wishlistSubscription;
  StreamSubscription<List<InspirationGalleryItem>>? _gallerySubscription;

  Future<void> initialize(InspirationGalleryRoutePayload routePayload) async {
    final routeContext = _buildRouteContext(routePayload);
    await _wishlistSubscription?.cancel();
    await _gallerySubscription?.cancel();
    final watchGallery = _watchGallery;
    if (watchGallery != null) {
      _gallerySubscription = watchGallery().listen((items) {
        if (isClosed) return;
        _emitLoadedItems(items, routeContext);
      });
    }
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
        _emitLoadedItems(items, routeContext);
        final refreshGallery = _refreshGallery;
        if (refreshGallery != null) {
          unawaited(refreshGallery().catchError((_) {}));
        }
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

  void _emitLoadedItems(
    List<InspirationGalleryItem> items,
    InspirationGalleryRouteContext routeContext,
  ) {
    if (isClosed) return;
    final filters = state.items.isEmpty
        ? _buildPresetFilters(routeContext)
        : state.filters;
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

  List<String> availableTagsForScope({
    String categoryId = '',
    String subCategoryId = '',
  }) {
    final category = categoryId.trim().toLowerCase();
    if (category.isEmpty) return const <String>[];

    final customTags = <String>[];
    for (final item in state.items) {
      if (!_matchesTagScope(item, categoryId, subCategoryId)) continue;
      for (final tag in item.displayTags) {
        if (isInspirationUserVisibleTag(tag)) customTags.add(tag);
      }
    }

    return FabricatorInspirationCategoryTagOptions.mergeWithCustom(
      FabricatorInspirationCategoryTagOptions.forScope(
        categoryId: categoryId,
        subCategoryId: subCategoryId,
      ),
      customTags,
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

  Future<void> refresh() async {
    final refreshGallery = _refreshGallery;
    if (refreshGallery == null) return;
    try {
      await refreshGallery(forceRefresh: true);
      if (!isClosed && state.error.isNotEmpty) {
        emit(state.copyWith(error: ''));
      }
    } catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(error: 'Unable to refresh designs. Please try again.'),
      );
    }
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
      categoryId = 'safety_grills';
    } else if (routeContext.flowKind == 'mainGate' ||
        routeContext.flowKind == 'entranceDoor' ||
        routeContext.flowKind == 'roomDoor') {
      categoryId = switch (routeContext.flowKind) {
        'mainGate' => 'main_gate',
        'entranceDoor' => 'entrance_door',
        'roomDoor' => 'room_door',
        _ => '',
      };
    } else if (routeContext.flowKind == 'aluminumPanel') {
      categoryId = 'wardrobe_panels';
    } else if (routeContext.flowKind == 'kitchenWardrobe') {
      categoryId = 'kitchen_cabinets';
      if (routeContext.flowLabel.isNotEmpty) {
        selectedTags.add(routeContext.flowLabel);
      }
    } else if (routeContext.flowKind == 'clothingWardrobe') {
      categoryId = 'clothing_wardrobe';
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
      // Only tags explicitly selected in the Admin publish flow belong in
      // the visible filter. allTags also contains search/index metadata.
      for (final tag in item.displayTags) {
        if (isInspirationUserVisibleTag(tag)) tagSet.add(tag);
      }
    }
    final available = tagSet.toList()..sort();
    return <String>['All', ...available];
  }

  bool _matchesTagScope(
    InspirationGalleryItem item,
    String categoryId,
    String subCategoryId,
  ) {
    final category = categoryId.trim().toLowerCase();
    final subCategory = subCategoryId.trim().toLowerCase();
    if (category.isNotEmpty &&
        !FabricatorCategoryTagContract.matchesCategory(
          categoryId: item.categoryId,
          subCategoryId: item.subCategoryId,
          tags: item.allTags,
          expectedCategoryId: category,
        )) {
      return false;
    }
    if (subCategory.isEmpty) return true;
    if (item.subCategoryId.trim().toLowerCase() == subCategory) return true;
    final structuredTag = switch (category) {
      'windows' => 'window_type:$subCategory',
      'space_designer' => 'space_room:$subCategory',
      'ceilings' => 'ceiling_room:$subCategory',
      'architecture' => 'exterior_plot:$subCategory',
      _ => '',
    };
    return structuredTag.isNotEmpty &&
        item.allTags.any((tag) => tag.trim().toLowerCase() == structuredTag);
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
    await _gallerySubscription?.cancel();
    return super.close();
  }
}
