class InspirationGalleryItem {
  const InspirationGalleryItem({
    required this.localId,
    required this.sourceCollection,
    required this.sourceDocumentId,
    required this.title,
    required this.tag,
    required this.allTags,
    required this.displayTags,
    required this.description,
    required this.category,
    required this.categoryId,
    required this.subCategory,
    required this.subCategoryId,
    this.heroImageUrl,
    this.fallbackImageUrl,
    this.galleryImageUrls = const [],
    this.architectureImageKinds = const [],
    this.architectureLayoutLocked = const [],
    this.productId,
    required this.aspectRatio,
    required this.isArchitecture,
    this.sourceUpdatedAt,
    required this.cachedAt,
    this.sourcePayload = const <String, dynamic>{},
  });

  final String localId;
  final String sourceCollection;
  final String sourceDocumentId;
  final String title;
  final String tag;
  final List<String> allTags;
  final List<String> displayTags;
  final String description;
  final String category;
  final String categoryId;
  final String subCategory;
  final String subCategoryId;
  final String? heroImageUrl;
  final String? fallbackImageUrl;
  final List<String> galleryImageUrls;
  final List<String> architectureImageKinds;
  final List<bool> architectureLayoutLocked;
  final String? productId;
  final double aspectRatio;
  final bool isArchitecture;
  final DateTime? sourceUpdatedAt;
  final DateTime cachedAt;
  final Map<String, dynamic> sourcePayload;

  bool get isProductSource => sourceCollection == 'products';

  bool get isGallerySource => sourceCollection == 'inspiration_gallery';
}
