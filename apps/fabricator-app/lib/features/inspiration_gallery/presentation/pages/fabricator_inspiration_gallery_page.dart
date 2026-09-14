import 'dart:async' show unawaited;
import 'package:get_estimates_catalog/gallery_route_visibility.dart';

import 'package:go_router/go_router.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/images/firestore_preview_aspect_ratio.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_filters.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class FabricatorInspirationGalleryPage extends StatefulWidget {
  const FabricatorInspirationGalleryPage({super.key, this.onBack});

  final VoidCallback? onBack;

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<FabricatorInspirationGalleryPage> createState() =>
      _FabricatorInspirationGalleryPageState();
}

class _FabricatorInspirationGalleryPageState
    extends State<FabricatorInspirationGalleryPage> {
  static const int _galleryPageSize = 8;
  static const _darkGalleryBackground = Color(0xFF000000);
  static const _darkGallerySurface = Color(0xFF3C3C3C);

  static const _kRoomGallerySubCategoryOptions = <_FilterOption>[
    _FilterOption(id: 'kitchen', label: 'Kitchen'),
    _FilterOption(id: 'living_room', label: 'Living Room'),
    _FilterOption(id: 'bedroom', label: 'Bedroom'),
    _FilterOption(id: 'home_office', label: 'Home Office'),
    _FilterOption(id: 'bathroom', label: 'Bathroom'),
    _FilterOption(id: 'dining_room', label: 'Dining Room'),
    _FilterOption(id: 'study_room', label: 'Study Room'),
    _FilterOption(id: 'restaurant', label: 'Restaurant'),
    _FilterOption(id: 'gaming_room', label: 'Gaming Room'),
    _FilterOption(id: 'office', label: 'Office'),
    _FilterOption(id: 'attic', label: 'Attic'),
    _FilterOption(id: 'toilet', label: 'Toilet'),
  ];
  static const _kArchitecturePlotSubCategoryOptions = <_FilterOption>[
    _FilterOption(id: '5_marla', label: '5 Marla'),
    _FilterOption(id: '8_marla', label: '8 Marla'),
    _FilterOption(id: '10_marla', label: '10 Marla'),
    _FilterOption(id: '1_kanal', label: '1 Kanal'),
    _FilterOption(id: '2_kanal', label: '2 Kanal'),
  ];

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _gridScrollController = ScrollController();
  int _visibleItemLimit = _galleryPageSize;
  bool _loadingMore = false;
  String _paginationSignature = '';
  int _filteredTotal = 0;

  @override
  void initState() {
    super.initState();
    _gridScrollController.addListener(_onGridScroll);
  }

  void _onGridScroll() {
    if (!_gridScrollController.hasClients || _loadingMore) return;
    if (_gridScrollController.position.extentAfter > 600) return;
    _loadNextVisibleBatch();
  }

  Future<void> _loadNextVisibleBatch() async {
    if (_loadingMore || _visibleItemLimit >= _filteredTotal) return;
    setState(() => _loadingMore = true);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    setState(() {
      _visibleItemLimit = (_visibleItemLimit + _galleryPageSize).clamp(
        0,
        _filteredTotal,
      );
      _loadingMore = false;
    });
  }

  InspirationGalleryCubit get _galleryCubit =>
      context.read<InspirationGalleryCubit>();
  InspirationGalleryFilters get _galleryFilters => _galleryCubit.state.filters;
  String get _filterCategoryId => _galleryFilters.categoryId;
  String get _filterSubCategoryId => _galleryFilters.subCategoryId;
  Set<String> get _filterSelectedTags => _galleryFilters.selectedTags;

  int get _activeFilterCount =>
      (_filterCategoryId.isNotEmpty ? 1 : 0) +
      (_filterSubCategoryId.isNotEmpty ? 1 : 0) +
      _filterSelectedTags.length;

  List<_FilterOption> get _categoryOptions =>
      isArchitectureGalleryRoute(_galleryCubit.state.routeContext.flowKind)
      ? const [_FilterOption(id: 'architecture', label: 'Architecture')]
      : const [
          _FilterOption(id: 'main_gate', label: 'Main Gates'),
          _FilterOption(id: 'entrance_door', label: 'Entrance Doors'),
          _FilterOption(id: 'room_door', label: 'Room Doors'),
          _FilterOption(id: 'windows', label: 'Windows'),
          _FilterOption(id: 'railings', label: 'Railings'),
          _FilterOption(id: 'safety_grills', label: 'Safety Grills'),
          _FilterOption(id: 'kitchen_cabinets', label: 'Kitchen Cabinets'),
          _FilterOption(id: 'clothing_wardrobe', label: 'Clothing Wardrobe'),
          _FilterOption(id: 'wardrobe_panels', label: 'Wardrobe Panels'),
          _FilterOption(id: 'space_designer', label: 'Space Designer'),
          _FilterOption(id: 'ceilings', label: 'Ceilings'),
        ];

  List<_FilterOption> _subCategoryOptionsFor(String categoryId) {
    switch (categoryId) {
      case 'windows':
        return const [
          _FilterOption(id: 'sliding_window', label: 'Sliding'),
          _FilterOption(id: 'open_hinged_window', label: 'Hinged'),
          _FilterOption(id: 'fixed_window', label: 'Fixed'),
        ];
      case 'space_designer':
      case 'ceilings':
        return _kRoomGallerySubCategoryOptions;
      case 'architecture':
        return _kArchitecturePlotSubCategoryOptions;
      default:
        return const [];
    }
  }

  void _showFilterSheet(BuildContext context, ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    var tempCatId = _filterCategoryId;
    var tempSubCatId = _filterSubCategoryId;
    var tempTags = <String>{..._filterSelectedTags};

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) {
          final categories = _categoryOptions;
          final subCategories = _subCategoryOptionsFor(tempCatId);
          return DraggableScrollableSheet(
            initialChildSize: 0.62,
            minChildSize: 0.4,
            maxChildSize: 0.92,
            expand: false,
            builder: (sheetContext, scrollController) => Container(
              decoration: BoxDecoration(
                color: isDark ? _darkGalleryBackground : Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(data.sr(20)),
                ),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: data.sy(10)),
                    child: Container(
                      width: data.sx(40),
                      height: data.sy(4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceElevated
                            : const Color(0xFFD1D5DB),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: data.sx(20),
                      vertical: data.sy(4),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Filters',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: data.sp(18).clamp(16.0, 18.0),
                            color: isDark
                                ? AppColors.darkText
                                : const Color(0xFF111827),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setSheet(() {
                            tempCatId = '';
                            tempSubCatId = '';
                            tempTags.clear();
                          }),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF4E8F70),
                            padding: EdgeInsets.zero,
                          ),
                          child: Text(
                            'Clear All',
                            style: TextStyle(
                              fontSize: data.sp(13).clamp(11.0, 13.0),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFE5E7EB),
                  ),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      padding: EdgeInsets.fromLTRB(
                        data.sx(20),
                        data.sy(16),
                        data.sx(20),
                        data.sy(8),
                      ),
                      children: [
                        if (categories.isNotEmpty) ...[
                          _filterLabel('Main Category', data),
                          SizedBox(height: data.sy(10)),
                          Wrap(
                            spacing: data.sx(8),
                            runSpacing: data.sy(8),
                            children: categories.map((category) {
                              final selected = tempCatId == category.id;
                              return _filterChip(
                                label: category.label,
                                selected: selected,
                                data: data,
                                onTap: () => setSheet(() {
                                  tempCatId = selected ? '' : category.id;
                                  tempSubCatId = '';
                                  tempTags = <String>{};
                                }),
                              );
                            }).toList(),
                          ),
                          SizedBox(height: data.sy(20)),
                        ],
                        if (subCategories.isNotEmpty) ...[
                          _filterLabel('Sub-category', data),
                          SizedBox(height: data.sy(10)),
                          Wrap(
                            spacing: data.sx(8),
                            runSpacing: data.sy(8),
                            children: subCategories.map((subCategory) {
                              final selected = tempSubCatId == subCategory.id;
                              return _filterChip(
                                label: subCategory.label,
                                selected: selected,
                                data: data,
                                onTap: () => setSheet(() {
                                  tempSubCatId = selected ? '' : subCategory.id;
                                  final allowedTags = _tagFilterOptionsFor(
                                    tempCatId,
                                    tempSubCatId,
                                  ).toSet();
                                  tempTags.removeWhere(
                                    (tag) => !allowedTags.contains(tag),
                                  );
                                }),
                              );
                            }).toList(),
                          ),
                          SizedBox(height: data.sy(20)),
                        ],
                        if (_tagFilterOptionsFor(
                          tempCatId,
                          tempSubCatId,
                        ).isNotEmpty) ...[
                          _filterLabel('Tags', data),
                          SizedBox(height: data.sy(10)),
                          Wrap(
                            spacing: data.sx(8),
                            runSpacing: data.sy(8),
                            children:
                                _tagFilterOptionsFor(
                                  tempCatId,
                                  tempSubCatId,
                                ).map((tag) {
                                  final selected = tempTags.contains(tag);
                                  return _filterChip(
                                    label: tag,
                                    selected: selected,
                                    data: data,
                                    onTap: () => setSheet(() {
                                      if (selected) {
                                        tempTags.remove(tag);
                                      } else {
                                        tempTags.add(tag);
                                      }
                                    }),
                                  );
                                }).toList(),
                          ),
                          SizedBox(height: data.sy(20)),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      data.sx(20),
                      data.sy(8),
                      data.sx(20),
                      data.sy(28),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          _galleryCubit.applyAdvancedFilters(
                            categoryId: tempCatId,
                            subCategoryId: tempSubCatId,
                            selectedTags: tempTags,
                          );
                          sheetContext.pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGrStart,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.symmetric(vertical: data.sy(14)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(data.sr(12)),
                          ),
                        ),
                        child: Text(
                          'Apply Filters',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: data.sp(15).clamp(13.0, 15.0),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _filterLabel(String text, ResponsivePageData data) => Padding(
    padding: EdgeInsets.only(bottom: data.sy(2)),
    child: Text(
      text,
      style: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: data.sp(14).clamp(12.0, 14.0),
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkText
            : const Color(0xFF374151),
      ),
    ),
  );

  List<String> _tagFilterOptionsFor(String categoryId, String subCategoryId) {
    return _galleryCubit.availableTagsForScope(
      categoryId: categoryId,
      subCategoryId: subCategoryId,
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required ResponsivePageData data,
    required VoidCallback onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(data.sr(20)),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(14),
        vertical: data.sy(7),
      ),
      decoration: BoxDecoration(
        color: selected
            ? const Color(0xFF4E8F70)
            : (Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkSurface
                  : Colors.white),
        borderRadius: BorderRadius.circular(data.sr(20)),
        border: Border.all(
          color: selected
              ? const Color(0xFF4E8F70)
              : (Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkBorder
                    : const Color(0xFFD1D5DB)),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected
              ? Colors.white
              : (Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkText
                    : const Color(0xFF374151)),
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          fontSize: data.sp(13).clamp(11.0, 13.0),
        ),
      ),
    ),
  );

  void _onTapGalleryItem(InspirationGalleryItem item) {
    context.pushNamed(
      AppRouter.fabricatorInspirationProductDetails,
      extra: _galleryCubit.buildProductRouteArguments(item),
    );
  }

  void _onToggleLike(InspirationGalleryItem item) {
    _galleryCubit.toggleWishlist(designId: item.id, title: item.title);
  }

  @override
  void dispose() {
    _gridScrollController
      ..removeListener(_onGridScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final galleryState = context.watch<InspirationGalleryCubit>().state;
    final filteredItems = galleryState.visibleItems;
    final nextPaginationSignature = <Object>[
      galleryState.filters.searchQuery,
      galleryState.filters.activeFilter,
      galleryState.filters.categoryId,
      galleryState.filters.subCategoryId,
      galleryState.filters.selectedTags.toList()..sort(),
    ].join('|');
    final paginationChanged = nextPaginationSignature != _paginationSignature;
    final visibleItems = filteredItems
        .take(paginationChanged ? _galleryPageSize : _visibleItemLimit)
        .toList(growable: false);
    _filteredTotal = filteredItems.length;
    if (paginationChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _paginationSignature == nextPaginationSignature) return;
        setState(() {
          _paginationSignature = nextPaginationSignature;
          _visibleItemLimit = _galleryPageSize;
          _loadingMore = false;
        });
      });
    }
    final galleryShowsEmptyPlaceholder =
        !galleryState.loading &&
        filteredItems.isEmpty &&
        galleryState.error.isEmpty;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBackground = isDark
        ? _darkGalleryBackground
        : const Color(0xFFF0F5F3);

    return ResponsivePage(
      designWidth: FabricatorInspirationGalleryPage._designWidth,
      designHeight: FabricatorInspirationGalleryPage._designHeight,
      backgroundColor: pageBackground,
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        final navBottomPad = EdgeInsets.only(
          bottom: data.fabricatorBottomNavOuterHeight + data.sy(8),
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ColoredBox(
                  color: isDark
                      ? _darkGalleryBackground
                      : const Color(0xFFF0F5F3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: data.sy(59)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
                        child: _buildHeader(context, data),
                      ),
                      SizedBox(height: data.sy(12)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: data.sx(8)),
                        child: _buildSearchBar(context, data),
                      ),
                      if (galleryState.error.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: data.sx(12),
                            vertical: data.sy(4),
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              galleryState.error,
                              style: TextStyle(
                                color: const Color(0xFFB91C1C),
                                fontSize: data.sp(12).clamp(10.0, 12.0),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      // filter row can be used in future
                      // if (displayFilters.isNotEmpty ||
                      //     _activeFilterCount > 0) ...[
                      //   SizedBox(height: data.sy(4)),
                      //   SizedBox(
                      //     height: data.sy(38).clamp(34.0, 42.0),
                      //     child: ListView(
                      //       scrollDirection: Axis.horizontal,
                      //       physics: const ClampingScrollPhysics(),
                      //       padding: EdgeInsets.symmetric(
                      //         horizontal: data.sx(8),
                      //       ),
                      //       children: [
                      //         for (final label in _appliedAdvancedFilters)
                      //           _topChip(
                      //             context,
                      //             data,
                      //             label: label,
                      //             selected: true,
                      //             onTap: () => _removeAdvancedFilter(label),
                      //           ),
                      //         if (_activeFilter != 'All' &&
                      //             !_appliedAdvancedFilters.contains(
                      //               _activeFilter,
                      //             ))
                      //           _topChip(
                      //             context,
                      //             data,
                      //             label: _activeFilter,
                      //             selected: true,
                      //             onTap: _galleryCubit.clearQuickFilter,
                      //           ),
                      //         for (final filter in displayFilters)
                      //           if (filter != 'All' &&
                      //               !_appliedAdvancedFilters.contains(filter) &&
                      //               filter != _activeFilter &&
                      //               isInspirationUserVisibleTag(filter))
                      //             _topChip(
                      //               context,
                      //               data,
                      //               label: filter,
                      //               selected: false,
                      //               onTap: () =>
                      //                   _galleryCubit.selectQuickFilter(filter),
                      //             ),
                      //       ],
                      //     ),
                      //   ),
                      // ],
                      SizedBox(height: data.sy(6)),
                    ],
                  ),
                ),
                Expanded(
                  child: ClipRect(
                    child: galleryShowsEmptyPlaceholder
                        ? RefreshIndicator(
                            onRefresh: _galleryCubit.refresh,
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: ClampingScrollPhysics(),
                              ),
                              padding: navBottomPad.add(
                                EdgeInsets.symmetric(horizontal: data.sx(24)),
                              ),
                              children: [
                                SizedBox(height: data.height * 0.18),
                                Icon(
                                  Icons.image_search_rounded,
                                  size: data.sr(52).clamp(44.0, 56.0),
                                  color: const Color(0xFFD1D5DB),
                                ),
                                SizedBox(height: data.sy(14)),
                                Text(
                                  'No designs found',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(16).clamp(14.0, 16.0),
                                    color: const Color(0xFF6B7280),
                                  ),
                                ),
                                SizedBox(height: data.sy(6)),
                                Text(
                                  'Images matching your selection will\nappear here once uploaded.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: data.sp(13).clamp(11.0, 13.0),
                                    color: const Color(0xFF9CA3AF),
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final gridColumns = constraints.maxWidth >= 1180
                                  ? 4
                                  : constraints.maxWidth >= 760
                                  ? 3
                                  : 2;
                              final horizontalGridPadding = data.sx(8);
                              final crossAxisSpacing = data.sx(12);
                              final tileWidth =
                                  (constraints.maxWidth -
                                      (horizontalGridPadding * 2) -
                                      (crossAxisSpacing * (gridColumns - 1))) /
                                  gridColumns;
                              return RefreshIndicator(
                                onRefresh: _galleryCubit.refresh,
                                child: MasonryGridView.builder(
                                  controller: _gridScrollController,
                                  physics: const AlwaysScrollableScrollPhysics(
                                    parent: ClampingScrollPhysics(),
                                  ),
                                  padding: navBottomPad.add(
                                    EdgeInsets.only(
                                      left: horizontalGridPadding,
                                      right: horizontalGridPadding,
                                    ),
                                  ),
                                  gridDelegate:
                                      SliverSimpleGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: gridColumns,
                                      ),
                                  mainAxisSpacing: data.sy(12),
                                  crossAxisSpacing: crossAxisSpacing,
                                  cacheExtent: constraints.maxHeight,
                                  itemCount: visibleItems.length,
                                  itemBuilder: (context, index) {
                                    final item = visibleItems[index];
                                    return RepaintBoundary(
                                      key: ValueKey(item.id),
                                      child: _GalleryCard(
                                        data: data,
                                        item: item,
                                        tileWidth: tileWidth,
                                        isLiked: galleryState.wishlist.isSaved(
                                          item.id,
                                        ),
                                        onTap: () => _onTapGalleryItem(item),
                                        onDoubleTap: () =>
                                            _onTapGalleryItem(item),
                                        onToggleLike: () => _onToggleLike(item),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
            if (galleryState.loading)
              Positioned.fill(
                child: ColoredBox(
                  color: pageBackground.withValues(alpha: isDark ? 0.84 : 0.7),
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF4E8F70),
                      strokeWidth: 2.5,
                    ),
                  ),
                ),
              ),
            if (_loadingMore &&
                !galleryState.loading &&
                filteredItems.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: data.fabricatorBottomNavOuterHeight + data.sy(8),
                child: IgnorePointer(
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.surface.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_loadingMore) ...[
                              const SizedBox.square(
                                dimension: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (_loadingMore)
                              Text(
                                'Loading more designs…',
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FabricatorBottomNav(
                data: data,
                activeTab: FabricatorNavTab.home,
                disableActiveState: true,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, ResponsivePageData data) {
    final foreground = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkText
        : Colors.black;
    return FabricatorBackTitleHeaderRow(
      data: data,
      title: 'Inspiration Gallery',
      foregroundColor: foreground,
      onBack: () {
        if (widget.onBack != null) {
          widget.onBack!();
          return;
        }
        if (context.canPop()) {
          context.pop();
          return;
        }
        context.goNamed(AppRouter.fabricatorInterface);
      },
    );
  }

  Widget _buildSearchBar(BuildContext context, ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: data.sy(49).clamp(46.0, 52.0),
      decoration: BoxDecoration(
        color: isDark ? _darkGallerySurface : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(41)),
        border: Border.all(
          color: isDark ? Colors.transparent : const Color(0xFFD7D7D7),
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            color: isDark ? AppColors.darkMutedText : const Color(0xFF9CA3AF),
            size: data.sr(18),
          ),
          SizedBox(width: data.sx(6)),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: _galleryCubit.updateSearchQuery,
              decoration: InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                filled: false,
                fillColor: Colors.transparent,
                focusColor: Colors.transparent,
                hoverColor: Colors.transparent,
                hintText: 'Search Designs...',
                hintStyle: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF9CA3AF),
                  fontSize: data.sp(14).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w400,
                ),
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF3E3E3E),
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          InkWell(
            onTap: () => _showFilterSheet(context, data),
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: Padding(
              padding: EdgeInsets.all(data.sr(4)),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _activeFilterCount > 0
                      ? ShaderMask(
                          shaderCallback: (bounds) =>
                              AppColors.primaryGrGradient.createShader(bounds),
                          blendMode: BlendMode.srcIn,
                          child: Icon(
                            Icons.tune_rounded,
                            color: Colors.white,
                            size: data.sr(20),
                          ),
                        )
                      : Icon(
                          Icons.tune_rounded,
                          color: isDark
                              ? AppColors.darkText
                              : const Color(0xFF8C95A3),
                          size: data.sr(20),
                        ),
                  if (_activeFilterCount > 0)
                    Positioned(
                      top: -5,
                      right: -3,
                      child: Container(
                        width: data.sr(9),
                        height: data.sr(9),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGrGradient,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryCard extends StatefulWidget {
  const _GalleryCard({
    required this.data,
    required this.item,
    required this.tileWidth,
    required this.isLiked,
    required this.onTap,
    required this.onDoubleTap,
    required this.onToggleLike,
  });

  final ResponsivePageData data;
  final InspirationGalleryItem item;
  final double tileWidth;
  final bool isLiked;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;
  final VoidCallback onToggleLike;

  @override
  State<_GalleryCard> createState() => _GalleryCardState();
}

class _GalleryCardState extends State<_GalleryCard> {
  late double _aspectRatio;

  @override
  void initState() {
    super.initState();
    _aspectRatio = _safeInitialAspectRatio(widget.item.initialAspectRatio);
    unawaited(_resolveAspectRatio());
  }

  @override
  void didUpdateWidget(covariant _GalleryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id == widget.item.id &&
        oldWidget.item.imageUrl == widget.item.imageUrl &&
        oldWidget.item.fallbackImageUrl == widget.item.fallbackImageUrl &&
        oldWidget.item.galleryImageUrls == widget.item.galleryImageUrls) {
      return;
    }
    _aspectRatio = _safeInitialAspectRatio(widget.item.initialAspectRatio);
    unawaited(_resolveAspectRatio());
  }

  Future<void> _resolveAspectRatio() async {
    final imageUri = _preferredImageUri;
    if (imageUri.isEmpty) return;
    final itemId = widget.item.id;
    final resolved = await resolveFirestorePreviewAspectRatio(
      imageUri,
      fallbackUri: widget.item.fallbackImageUrl,
    );
    if (!mounted || widget.item.id != itemId) return;
    final ratio = _safeInitialAspectRatio(resolved);
    if ((_aspectRatio - ratio).abs() < 0.001) return;
    setState(() => _aspectRatio = ratio);
  }

  static double _safeInitialAspectRatio(double ratio) {
    if (!ratio.isFinite || ratio <= 0) {
      return kSquarePreviewAspectRatio;
    }
    return ratio.clamp(0.05, 20.0);
  }

  String get _preferredImageUri {
    final thumbnailUri = widget.item.imageUrl.trim();
    if (thumbnailUri.isNotEmpty) return thumbnailUri;
    final primaryGalleryUri = widget.item.galleryImageUrls
        .map((uri) => uri.trim())
        .firstWhere((uri) => uri.isNotEmpty, orElse: () => '');
    if (primaryGalleryUri.isNotEmpty) return primaryGalleryUri;
    final fallbackUri = widget.item.fallbackImageUrl.trim();
    if (fallbackUri.isNotEmpty) return fallbackUri;
    return thumbnailUri;
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final tileWidth = widget.tileWidth;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final preferredImageUri = _preferredImageUri;
    final ratio = _aspectRatio;
    final memPx = (tileWidth * MediaQuery.devicePixelRatioOf(context)).round();
    final memCacheHeight = (memPx / ratio).round();

    return GestureDetector(
      onTap: widget.onTap,
      onDoubleTap: widget.onDoubleTap,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(data.sr(12)),
        child: AspectRatio(
          aspectRatio: ratio,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              borderRadius: BorderRadius.circular(data.sr(12)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (preferredImageUri.isNotEmpty)
                  Positioned.fill(
                    child: LayoutBuilder(
                      builder: (context, constraints) => FirestoreImage(
                        uri: preferredImageUri,
                        fit: BoxFit.contain,
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                        memCacheWidth: memPx,
                        memCacheHeight: memCacheHeight,
                        fallbackUri: widget.item.fallbackImageUrl,
                        fadeInDuration: Duration.zero,
                        placeholder: ColoredBox(
                          color: isDark
                              ? AppColors.darkSurfaceElevated
                              : const Color(0xFFE5E7EB),
                        ),
                      ),
                    ),
                  )
                else
                  ColoredBox(
                    color: isDark
                        ? AppColors.darkSurfaceElevated
                        : const Color(0xFFE5E7EB),
                  ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x0022141E), Color(0x6B22141E)],
                      stops: [0.7, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  top: data.sy(6),
                  right: data.sx(6),
                  child: InkWell(
                    onTap: widget.onToggleLike,
                    child: Icon(
                      widget.isLiked
                          ? Icons.favorite
                          : Icons.favorite_border_rounded,
                      color: widget.isLiked
                          ? const Color(0xFFE74C5B)
                          : Colors.white,
                      size: data.sr(24).clamp(20.0, 24.0),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterOption {
  const _FilterOption({required this.id, required this.label});

  final String id;
  final String label;
}
