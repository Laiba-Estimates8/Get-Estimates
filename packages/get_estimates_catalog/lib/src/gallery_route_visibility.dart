/// Architecture discovery belongs to the home category's plot-size routes.
bool isArchitectureGalleryRoute(String flowKind) =>
    flowKind == 'exteriorPlot' || flowKind == 'exteriorPlotAll';

bool isArchitectureGalleryProduct(String categoryId, Iterable<String> tags) =>
    categoryId.trim().toLowerCase() == 'architecture' ||
    tags.any((tag) {
      final value = tag.trim().toLowerCase();
      return value == 'home_category:architecture' ||
          value.startsWith('exterior_plot:');
    });

bool isProductVisibleInGalleryRoute({
  required String flowKind,
  required String categoryId,
  required Iterable<String> tags,
}) =>
    isArchitectureGalleryRoute(flowKind) ||
    !isArchitectureGalleryProduct(categoryId, tags);
