import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_filters.dart';
import 'package:get_estimates_catalog/gallery_route_visibility.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/support/fabricator_category_tag_contract.dart';

class BuildInspirationGalleryViewUseCase {
  const BuildInspirationGalleryViewUseCase();

  InspirationGalleryViewData call({
    required List<InspirationGalleryItem> items,
    required List<String> availableFilters,
    required InspirationGalleryFilters filters,
    required InspirationGalleryRouteContext routeContext,
  }) {
    final isDirectFromHomeGallery =
        routeContext.flowKind.isEmpty &&
        !routeContext.windowEstimatesPresent &&
        routeContext.wardrobeSubCategoryId.isEmpty &&
        routeContext.spaceRoomId.isEmpty &&
        routeContext.exteriorPlotId.isEmpty &&
        routeContext.ceilingRoomId.isEmpty &&
        routeContext.flowLabel.isEmpty;
    final displayFilters = isDirectFromHomeGallery
        ? availableFilters
        : availableFilters
              .where((filter) => filter.toLowerCase() != 'all')
              .toList(growable: false);
    final routeItems = items
        .where(
          (item) => isProductVisibleInGalleryRoute(
            flowKind: routeContext.flowKind,
            categoryId: item.categoryId,
            tags: item.allTags,
          ),
        )
        .toList(growable: false);
    final baseItems = _baseItemsForRoute(routeItems, routeContext);
    final advancedItems = _applyAdvancedFilters(baseItems, filters);
    final visibleItems = advancedItems
        .where((item) {
          final matchesFilter =
              filters.activeFilter == 'All' ||
              _filterChipMatchesTag(item.tag, filters.activeFilter) ||
              item.allTags.any(
                (tag) => _filterChipMatchesTag(tag, filters.activeFilter),
              );
          final query = filters.searchQuery.trim().toLowerCase();
          final matchesSearch =
              query.isEmpty ||
              item.title.toLowerCase().contains(query) ||
              item.category.toLowerCase().contains(query) ||
              item.subCategory.toLowerCase().contains(query) ||
              item.tag.toLowerCase().contains(query) ||
              item.allTags.any((tag) => tag.toLowerCase().contains(query));
          return matchesFilter &&
              matchesSearch &&
              item.imageUrl.trim().isNotEmpty;
        })
        .toList(growable: false);

    return InspirationGalleryViewData(
      displayFilters: displayFilters,
      visibleItems: visibleItems,
      isDirectFromHomeGallery: isDirectFromHomeGallery,
    );
  }

  static const _windowGallerySubCategoryIds = {
    'sliding_window',
    'open_hinged_window',
    'fixed_window',
  };
  List<InspirationGalleryItem> _baseItemsForRoute(
    List<InspirationGalleryItem> items,
    InspirationGalleryRouteContext routeContext,
  ) {
    final flowKind = routeContext.flowKind;
    if (flowKind == 'spaceDesigner' && routeContext.flowLabel.isNotEmpty) {
      return items
          .where(
            (item) => _matchesSpaceSelection(
              item,
              routeContext.flowLabel,
              routeContext.spaceRoomId,
            ),
          )
          .toList(growable: false);
    }
    if (flowKind == 'kitchenWardrobe' || flowKind == 'clothingWardrobe') {
      final expectedCategoryId = flowKind == 'kitchenWardrobe'
          ? 'kitchen_cabinets'
          : 'clothing_wardrobe';
      return items
          .where(
            (item) => _matchesWardrobeSelection(
              item,
              expectedCategoryId,
              routeContext.flowLabel,
            ),
          )
          .toList(growable: false);
    }
    if (flowKind == 'safetyGrills') {
      return items
          .where((item) => _matchesCategory(item, 'safety_grills'))
          .toList(growable: false);
    }
    final doorsGateSubCategoryId = _doorsGateSubCategoryForRoute(flowKind);
    if (doorsGateSubCategoryId != null) {
      return items
          .where((item) => _matchesCategory(item, doorsGateSubCategoryId))
          .toList(growable: false);
    }
    final isWindowEstimateFlow =
        flowKind == 'windowEstimate' || routeContext.windowEstimatesPresent;
    if (isWindowEstimateFlow) {
      return _windowEstimateDisplayPool(items, routeContext);
    }
    if (flowKind == 'aluminumPanel') {
      return items
          .where((item) => _matchesCategory(item, 'wardrobe_panels'))
          .toList(growable: false);
    }
    return List<InspirationGalleryItem>.from(items);
  }

  List<InspirationGalleryItem> _applyAdvancedFilters(
    List<InspirationGalleryItem> items,
    InspirationGalleryFilters filters,
  ) {
    if (filters.categoryId.isEmpty &&
        filters.subCategoryId.isEmpty &&
        filters.selectedTags.isEmpty) {
      return items;
    }

    return items
        .where((item) {
          if (filters.categoryId.isNotEmpty) {
            final wantWindows = filters.categoryId == 'windows';
            final categoryOk =
                _matchesCategory(item, filters.categoryId) ||
                (wantWindows && _isWindowsGalleryItem(item));
            if (!categoryOk) return false;
          }
          if (filters.subCategoryId.isNotEmpty) {
            final structuredTag = switch (filters.categoryId) {
              'windows' => 'window_type:${filters.subCategoryId}',
              'space_designer' => 'space_room:${filters.subCategoryId}',
              'ceilings' => 'ceiling_room:${filters.subCategoryId}',
              'architecture' => 'exterior_plot:${filters.subCategoryId}',
              _ => '',
            };
            final subCategoryOk =
                item.subCategoryId == filters.subCategoryId ||
                (structuredTag.isNotEmpty &&
                    item.allTags.any(
                      (tag) =>
                          tag.trim().toLowerCase() ==
                          structuredTag.toLowerCase(),
                    ));
            if (!subCategoryOk) return false;
          }
          if (filters.selectedTags.isNotEmpty &&
              !filters.selectedTags.any(
                (chip) =>
                    item.allTags.any(
                      (tag) => _filterChipMatchesTag(tag, chip),
                    ) ||
                    _filterChipMatchesTag(item.tag, chip),
              )) {
            return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  bool _matchesSpaceSelection(
    InspirationGalleryItem item,
    String flowLabel,
    String roomId,
  ) {
    if (item.categoryId.isNotEmpty && item.categoryId != 'space_designer') {
      return false;
    }
    if (flowLabel.isNotEmpty) {
      final lower = flowLabel.toLowerCase();
      if (item.allTags.any((tag) => tag.toLowerCase() == lower)) return true;
    }
    if (roomId.isNotEmpty) {
      final needle = 'space_room:$roomId'.toLowerCase();
      if (item.allTags.any((tag) => tag.toLowerCase() == needle)) return true;
      if (item.subCategoryId == roomId) return true;
    }
    return false;
  }

  bool _matchesWardrobeSelection(
    InspirationGalleryItem item,
    String expectedCategoryId,
    String flowLabel,
  ) {
    if (_matchesCategory(item, expectedCategoryId)) return true;
    if (flowLabel.isNotEmpty) {
      final lower = flowLabel.toLowerCase();
      if (item.allTags.any((tag) => tag.toLowerCase() == lower)) return true;
    }
    return false;
  }

  bool _matchesCategory(
    InspirationGalleryItem item,
    String expectedCategoryId,
  ) {
    return FabricatorCategoryTagContract.matchesCategory(
      categoryId: item.categoryId,
      subCategoryId: item.subCategoryId,
      tags: item.allTags,
      expectedCategoryId: expectedCategoryId,
    );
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

  bool _rawTextImpliesUpvc(String raw) {
    final text = raw.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
    if (text.isEmpty) return false;
    if (text == 'upvc' || text == 'pvcu') return true;
    return text.contains('upvc');
  }

  bool _rawTextImpliesAluminum(String raw) {
    final text = raw.toLowerCase();
    return text.contains('aluminum') || text.contains('aluminium');
  }

  bool _itemHasWindowMaterial(InspirationGalleryItem item, String family) {
    bool scan(String value) {
      if (value.isEmpty) return false;
      return family == 'upvc'
          ? _rawTextImpliesUpvc(value)
          : _rawTextImpliesAluminum(value);
    }

    if (item.allTags.any(scan)) return true;
    if (scan(item.tag)) return true;
    if (scan(item.category)) return true;
    if (scan(item.subCategory)) return true;
    return false;
  }

  bool _itemHasExplicitUpvcAnywhere(InspirationGalleryItem item) {
    bool one(String value) => value.isNotEmpty && _rawTextImpliesUpvc(value);
    if (item.allTags.any(one)) return true;
    return one(item.tag) ||
        one(item.category) ||
        one(item.subCategory) ||
        one(item.title) ||
        one(item.description);
  }

  bool _itemHasExplicitAluminumAnywhere(InspirationGalleryItem item) {
    bool one(String value) =>
        value.isNotEmpty && _rawTextImpliesAluminum(value);
    if (item.allTags.any(one)) return true;
    return one(item.tag) ||
        one(item.category) ||
        one(item.subCategory) ||
        one(item.title) ||
        one(item.description);
  }

  bool _windowMaterialMatchesRoute(
    InspirationGalleryItem item,
    InspirationGalleryRouteContext routeContext,
  ) {
    final family = _windowMaterialFamily(routeContext.windowMaterialType);
    if (family == null) return true;
    if (_itemHasWindowMaterial(item, family)) return true;
    final hasUpvc = _itemHasExplicitUpvcAnywhere(item);
    final hasAluminum = _itemHasExplicitAluminumAnywhere(item);
    if (!hasUpvc && !hasAluminum) return true;
    if (family == 'upvc') return !(hasAluminum && !hasUpvc);
    if (family == 'aluminum') return !(hasUpvc && !hasAluminum);
    return true;
  }

  bool _isWindowsGalleryItem(InspirationGalleryItem item) {
    final subId = item.subCategoryId.toLowerCase().trim();
    if (_windowGallerySubCategoryIds.contains(subId)) return true;
    final categoryId = item.categoryId.toLowerCase().trim();
    if (categoryId == 'windows' || categoryId == 'window') return true;
    final category = item.category.toLowerCase();
    if (category.contains('window')) return true;
    final title = item.title.toLowerCase();
    if (title.contains('window')) return true;
    return item.allTags.any((tag) {
      final value = tag.toLowerCase();
      return value == 'windows' ||
          value == 'window' ||
          value.startsWith('window_type:') ||
          value.startsWith('window_panels:') ||
          value.contains('single glaze') ||
          value.contains('double glaze');
    });
  }

  bool _matchesWindowSelection(
    InspirationGalleryItem item,
    InspirationGalleryRouteContext routeContext,
  ) {
    if (!_isWindowsGalleryItem(item)) return false;
    if (!_windowMaterialMatchesRoute(item, routeContext)) return false;

    if (routeContext.windowTypeId.isNotEmpty) {
      final needle = 'window_type:${routeContext.windowTypeId}'.toLowerCase();
      final typeTags = item.allTags
          .map((tag) => tag.toLowerCase())
          .where((tag) => tag.startsWith('window_type:'))
          .toList(growable: false);
      if (typeTags.isNotEmpty &&
          !item.allTags.any((tag) => tag.toLowerCase() == needle)) {
        return false;
      }
    }

    if (routeContext.windowPanelCount >= 1) {
      final hasPanelTag = item.allTags.any(
        (tag) => tag.toLowerCase().startsWith('window_panels:'),
      );
      if (hasPanelTag) {
        final needle = 'window_panels:${routeContext.windowPanelCount}'
            .toLowerCase();
        if (!item.allTags.any((tag) => tag.toLowerCase() == needle)) {
          return false;
        }
      }
    }
    return true;
  }

  List<InspirationGalleryItem> _windowEstimateDisplayPool(
    List<InspirationGalleryItem> source,
    InspirationGalleryRouteContext routeContext,
  ) {
    final strict = source
        .where((item) => _matchesWindowSelection(item, routeContext))
        .toList(growable: false);
    if (strict.isNotEmpty) return strict;
    final loose = source.where(_isWindowsGalleryItem).toList(growable: false);
    if (loose.isNotEmpty) return loose;
    return List<InspirationGalleryItem>.from(source);
  }

  bool _filterChipMatchesTag(String docTag, String chipLabel) {
    if (docTag == chipLabel) return true;
    if (docTag.toLowerCase() == chipLabel.toLowerCase()) return true;
    final chip = chipLabel.trim();
    final chipNorm = chip.toUpperCase().replaceAll(RegExp(r'[\s_-]'), '');
    if (chipNorm.contains('UPVC') || _rawTextImpliesUpvc(chip)) {
      return _rawTextImpliesUpvc(docTag);
    }
    if (chipNorm.contains('ALUM') || _rawTextImpliesAluminum(chip)) {
      return _rawTextImpliesAluminum(docTag);
    }
    return false;
  }

  String? _doorsGateSubCategoryForRoute(String flowKind) {
    return switch (flowKind) {
      'mainGate' => 'main_gate',
      'entranceDoor' => 'entrance_door',
      'roomDoor' => 'room_door',
      _ => null,
    };
  }
}

class InspirationGalleryViewData {
  const InspirationGalleryViewData({
    this.displayFilters = const <String>['All'],
    this.visibleItems = const <InspirationGalleryItem>[],
    this.isDirectFromHomeGallery = true,
  });

  final List<String> displayFilters;
  final List<InspirationGalleryItem> visibleItems;
  final bool isDirectFromHomeGallery;
}
