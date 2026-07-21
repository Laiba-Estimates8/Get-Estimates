import 'package:app/core/images/firestore_preview_aspect_ratio.dart';

class InspirationGalleryItem {
  const InspirationGalleryItem({
    required this.id,
    required this.title,
    required this.tag,
    required this.allTags,
    required this.displayTags,
    required this.description,
    this.descriptionHtml = '',
    required this.category,
    required this.categoryId,
    required this.subCategory,
    required this.subCategoryId,
    this.imageUrl = '',
    this.fallbackImageUrl = '',
    this.galleryImageUrls = const <String>[],
    this.productId = '',
    this.initialAspectRatio = kPortraitPreviewAspectRatio,
  });

  final String id;
  final String title;
  final String tag;
  final List<String> allTags;
  final List<String> displayTags;
  final String description;
  final String descriptionHtml;
  final String category;
  final String categoryId;
  final String subCategory;
  final String subCategoryId;
  final String imageUrl;
  final String fallbackImageUrl;
  final List<String> galleryImageUrls;
  final String productId;
  final double initialAspectRatio;

  InspirationGalleryItem copyWith({
    String? id,
    String? title,
    String? tag,
    List<String>? allTags,
    List<String>? displayTags,
    String? description,
    String? descriptionHtml,
    String? category,
    String? categoryId,
    String? subCategory,
    String? subCategoryId,
    String? imageUrl,
    String? fallbackImageUrl,
    List<String>? galleryImageUrls,
    String? productId,
    double? initialAspectRatio,
  }) {
    return InspirationGalleryItem(
      id: id ?? this.id,
      title: title ?? this.title,
      tag: tag ?? this.tag,
      allTags: allTags ?? this.allTags,
      displayTags: displayTags ?? this.displayTags,
      description: description ?? this.description,
      descriptionHtml: descriptionHtml ?? this.descriptionHtml,
      category: category ?? this.category,
      categoryId: categoryId ?? this.categoryId,
      subCategory: subCategory ?? this.subCategory,
      subCategoryId: subCategoryId ?? this.subCategoryId,
      imageUrl: imageUrl ?? this.imageUrl,
      fallbackImageUrl: fallbackImageUrl ?? this.fallbackImageUrl,
      galleryImageUrls: galleryImageUrls ?? this.galleryImageUrls,
      productId: productId ?? this.productId,
      initialAspectRatio: initialAspectRatio ?? this.initialAspectRatio,
    );
  }
}
