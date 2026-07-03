class InspirationGalleryFilters {
  const InspirationGalleryFilters({
    this.searchQuery = '',
    this.activeFilter = 'All',
    this.categoryId = '',
    this.subCategoryId = '',
    this.selectedTags = const <String>{},
  });

  final String searchQuery;
  final String activeFilter;
  final String categoryId;
  final String subCategoryId;
  final Set<String> selectedTags;

  InspirationGalleryFilters copyWith({
    String? searchQuery,
    String? activeFilter,
    String? categoryId,
    String? subCategoryId,
    Set<String>? selectedTags,
  }) {
    return InspirationGalleryFilters(
      searchQuery: searchQuery ?? this.searchQuery,
      activeFilter: activeFilter ?? this.activeFilter,
      categoryId: categoryId ?? this.categoryId,
      subCategoryId: subCategoryId ?? this.subCategoryId,
      selectedTags: selectedTags ?? this.selectedTags,
    );
  }
}

class InspirationGalleryRouteContext {
  const InspirationGalleryRouteContext({
    this.flowKind = '',
    this.flowLabel = '',
    this.spaceRoomId = '',
    this.exteriorPlotId = '',
    this.ceilingRoomId = '',
    this.wardrobeSubCategoryId = '',
    this.railingsGrillsLine = '',
    this.windowTypeId = '',
    this.windowMaterialType = '',
    this.windowPanelCount = 0,
    this.windowEstimatesPresent = false,
  });

  final String flowKind;
  final String flowLabel;
  final String spaceRoomId;
  final String exteriorPlotId;
  final String ceilingRoomId;
  final String wardrobeSubCategoryId;
  final String railingsGrillsLine;
  final String windowTypeId;
  final String windowMaterialType;
  final int windowPanelCount;
  final bool windowEstimatesPresent;
}
