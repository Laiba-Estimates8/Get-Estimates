import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/toggle_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_wishlist_usecase.dart';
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
  });

  const InspirationGalleryState.initial()
    : loading = true,
      error = '',
      items = const <InspirationGalleryItem>[],
      availableFilters = const <String>['All'],
      filters = const InspirationGalleryFilters(),
      wishlist = const InspirationWishlistState(),
      routeContext = const InspirationGalleryRouteContext();

  final bool loading;
  final String error;
  final List<InspirationGalleryItem> items;
  final List<String> availableFilters;
  final InspirationGalleryFilters filters;
  final InspirationWishlistState wishlist;
  final InspirationGalleryRouteContext routeContext;

  InspirationGalleryState copyWith({
    bool? loading,
    String? error,
    List<InspirationGalleryItem>? items,
    List<String>? availableFilters,
    InspirationGalleryFilters? filters,
    InspirationWishlistState? wishlist,
    InspirationGalleryRouteContext? routeContext,
  }) {
    return InspirationGalleryState(
      loading: loading ?? this.loading,
      error: error ?? this.error,
      items: items ?? this.items,
      availableFilters: availableFilters ?? this.availableFilters,
      filters: filters ?? this.filters,
      wishlist: wishlist ?? this.wishlist,
      routeContext: routeContext ?? this.routeContext,
    );
  }
}

class InspirationGalleryCubit extends Cubit<InspirationGalleryState> {
  InspirationGalleryCubit(
    this._loadGallery,
    this._watchWishlist,
    this._toggleWishlist,
  ) : super(const InspirationGalleryState.initial());

  final LoadInspirationGalleryUseCase _loadGallery;
  final WatchInspirationWishlistUseCase _watchWishlist;
  final ToggleInspirationWishlistUseCase _toggleWishlist;

  StreamSubscription<InspirationWishlistState>? _wishlistSubscription;

  Future<void> initialize(InspirationGalleryRouteContext routeContext) async {
    await _wishlistSubscription?.cancel();
    _wishlistSubscription = _watchWishlist().listen((wishlist) {
      emit(state.copyWith(wishlist: wishlist));
    });
    emit(state.copyWith(loading: true, error: '', routeContext: routeContext));
    final result = await _loadGallery();
    result.when(
      success: (items) {
        final filters = _buildPresetFilters(routeContext);
        emit(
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
        emit(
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
    emit(state.copyWith(filters: state.filters.copyWith(searchQuery: value)));
  }

  void selectQuickFilter(String filter) {
    emit(state.copyWith(filters: state.filters.copyWith(activeFilter: filter)));
  }

  void clearQuickFilter() {
    emit(state.copyWith(filters: state.filters.copyWith(activeFilter: 'All')));
  }

  void applyAdvancedFilters({
    required String categoryId,
    required String subCategoryId,
    required Set<String> selectedTags,
  }) {
    emit(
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
    emit(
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
        if (_isUserVisibleTag(tag)) tagSet.add(tag);
      }
      if (_isUserVisibleTag(item.tag)) tagSet.add(item.tag);
    }
    final available = tagSet.toList()..sort();
    return <String>['All', ...available];
  }

  bool _isUserVisibleTag(String raw) {
    final tag = raw.trim();
    if (tag.isEmpty) return false;
    if (tag.contains(':') || tag.contains('：')) return false;
    final lower = tag.toLowerCase();
    return !lower.startsWith('exterior_plot:') &&
        !lower.startsWith('window_type:') &&
        !lower.startsWith('wardrobe_subcat:') &&
        !lower.startsWith('ceiling_room:') &&
        !lower.startsWith('space_room:') &&
        !lower.startsWith('railings_line:') &&
        !lower.startsWith('pillar:');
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

  @override
  Future<void> close() async {
    await _wishlistSubscription?.cancel();
    return super.close();
  }
}
