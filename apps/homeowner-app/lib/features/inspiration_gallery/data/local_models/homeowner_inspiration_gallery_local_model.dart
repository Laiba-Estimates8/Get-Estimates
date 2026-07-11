import 'dart:convert';

import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';

class HomeownerInspirationGalleryLocalModel {
  const HomeownerInspirationGalleryLocalModel({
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
    required this.sourcePayload,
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

  String get allTagsJson => jsonEncode(allTags);

  String get displayTagsJson => jsonEncode(displayTags);

  String get galleryImageUrlsJson => jsonEncode(galleryImageUrls);

  String get architectureImageKindsJson => jsonEncode(architectureImageKinds);

  String get architectureLayoutLockedJson =>
      jsonEncode(architectureLayoutLocked);

  String get sourcePayloadJson => jsonEncode(sourcePayload);

  InspirationGalleryItem toEntity() {
    return InspirationGalleryItem(
      localId: localId,
      sourceCollection: sourceCollection,
      sourceDocumentId: sourceDocumentId,
      title: title,
      tag: tag,
      allTags: allTags,
      displayTags: displayTags,
      description: description,
      category: category,
      categoryId: categoryId,
      subCategory: subCategory,
      subCategoryId: subCategoryId,
      heroImageUrl: heroImageUrl,
      fallbackImageUrl: fallbackImageUrl,
      galleryImageUrls: galleryImageUrls,
      architectureImageKinds: architectureImageKinds,
      architectureLayoutLocked: architectureLayoutLocked,
      productId: productId,
      aspectRatio: aspectRatio,
      isArchitecture: isArchitecture,
      sourceUpdatedAt: sourceUpdatedAt,
      cachedAt: cachedAt,
      sourcePayload: sourcePayload,
    );
  }

  static HomeownerInspirationGalleryLocalModel fromRecord(
    HomeownerInspirationGalleryRecord record,
  ) {
    return HomeownerInspirationGalleryLocalModel(
      localId: record.localId,
      sourceCollection: record.sourceCollection,
      sourceDocumentId: record.sourceDocumentId,
      title: record.title,
      tag: record.tag,
      allTags: _decodeStringList(record.allTagsJson),
      displayTags: _decodeStringList(record.displayTagsJson),
      description: record.description,
      category: record.category,
      categoryId: record.categoryId,
      subCategory: record.subCategory,
      subCategoryId: record.subCategoryId,
      heroImageUrl: record.heroImageUrl,
      fallbackImageUrl: record.fallbackImageUrl,
      galleryImageUrls: _decodeStringList(record.galleryImageUrlsJson),
      architectureImageKinds: _decodeStringList(
        record.architectureImageKindsJson,
      ),
      architectureLayoutLocked: _decodeBoolList(
        record.architectureLayoutLockedJson,
      ),
      productId: record.productId,
      aspectRatio: record.aspectRatio,
      isArchitecture: record.isArchitecture,
      sourceUpdatedAt: record.sourceUpdatedAt,
      cachedAt: record.cachedAt,
      sourcePayload: _decodeJsonMap(record.sourcePayloadJson),
    );
  }

  static List<String> _decodeStringList(String jsonValue) {
    final decoded = jsonDecode(jsonValue);
    if (decoded is! List) return const <String>[];
    return decoded
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  static List<bool> _decodeBoolList(String jsonValue) {
    final decoded = jsonDecode(jsonValue);
    if (decoded is! List) return const <bool>[];
    return decoded
        .map(
          (item) => item == true || item == 1 || item == 'true' || item == '1',
        )
        .toList(growable: false);
  }

  static Map<String, dynamic> _decodeJsonMap(String jsonValue) {
    final decoded = jsonDecode(jsonValue);
    if (decoded is! Map) return const <String, dynamic>{};
    return Map<String, dynamic>.from(decoded);
  }
}
