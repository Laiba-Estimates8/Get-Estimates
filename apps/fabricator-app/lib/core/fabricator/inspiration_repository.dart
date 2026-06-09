import 'dart:async' show unawaited;

import 'package:app/core/fabricator/inspiration_gallery_active_query.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/images/firestore_image_uris.dart';

class InspirationProduct {
  const InspirationProduct({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.category,
    required this.subcategory,
    required this.categoryId,
    required this.subCategoryId,
    this.allTags = const [],
    this.tag = '',
    this.displayTags = const [],
    this.description = '',
    this.galleryImageUrls = const [],
    this.productId = '',
    this.fallbackImageUrl = '',
  });

  final String id;
  final String title;
  final String imageUrl;
  final String category;
  final String subcategory;
  final String categoryId;
  final String subCategoryId;
  final List<String> allTags;
  final String tag;
  final List<String> displayTags;
  final String description;
  final List<String> galleryImageUrls;
  final String productId;
  final String fallbackImageUrl;
}

bool inspirationRowIsArchitectureCategory({
  required String category,
  required String categoryId,
  required String subCategory,
  required String subCategoryId,
  required List<String> allTags,
}) {
  bool matchesArchitectureValue(String value) {
    final normalized = value.toLowerCase().trim();
    if (normalized.isEmpty) return false;
    return normalized == 'architecture' ||
        normalized == 'architectural' ||
        normalized.contains('architecture');
  }

  if (matchesArchitectureValue(category) ||
      matchesArchitectureValue(categoryId) ||
      matchesArchitectureValue(subCategory) ||
      matchesArchitectureValue(subCategoryId)) {
    return true;
  }
  return allTags.any(
    (tag) {
      final normalized = tag.toLowerCase().trim();
      return normalized.startsWith('exterior_plot:') ||
          matchesArchitectureValue(normalized);
    },
  );
}

class InspirationRepository {
  InspirationRepository._();

  static List<InspirationProduct> _all = const [];
  static DateTime? _lastLoadedAt;

  static const sessionCacheTtl = Duration(minutes: 10);

  static List<InspirationProduct> get all => List.unmodifiable(_all);

  static bool get hasFreshSessionCache {
    if (_all.isEmpty || _lastLoadedAt == null) return false;
    return DateTime.now().difference(_lastLoadedAt!) < sessionCacheTtl;
  }

  static void replaceAll(List<InspirationProduct> products) {
    _all = List<InspirationProduct>.from(products);
    _lastLoadedAt = DateTime.now();
  }

  static List<String> _readStringList(dynamic value) {
    if (value is! List) return const <String>[];
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static bool _isVisibleToFabricator(List<String> rawTargetApps) {
    final targets = rawTargetApps
        .map((item) => item.trim().toLowerCase())
        .where((item) => item.isNotEmpty)
        .toSet();
    if (targets.isEmpty) return true;
    return targets.contains('fabricator') || targets.contains('homeowner');
  }

  static ({String displayUri, String fallbackUri}) heroAndFallbackForGalleryTile(
    Map<String, dynamic> data,
    List<String> galleryUris,
  ) {
    final thumb = (data['thumbnailUrl'] ?? '').toString().trim();
    final fullSize = galleryUris.isNotEmpty
        ? galleryUris.first
        : (resolveFirestoreImageUri(data)?.trim() ?? '');
    if (thumb.isNotEmpty && thumb != fullSize) {
      return (displayUri: thumb, fallbackUri: fullSize);
    }
    return (displayUri: fullSize, fallbackUri: '');
  }

  static List<String> _mergeTagsForSearch(Map<String, dynamic> data) {
    final fromList = _readStringList(data['tags']);
    final singleTag = (data['tag'] ?? '').toString().trim();
    final category = (data['category'] ?? '').toString().trim();
    final sub = (data['subCategory'] ?? '').toString().trim();
    return {
      ...fromList,
      if (singleTag.isNotEmpty) singleTag,
      if (category.isNotEmpty) category,
      if (sub.isNotEmpty) sub,
    }.toList();
  }

  static Future<void> refreshFromFirestore() async {
    final galleryDocs = await fetchActiveInspirationGalleryDocuments();
    final out = <InspirationProduct>[];
    for (final doc in galleryDocs) {
      final data = doc.data();
      final targetApps = _readStringList(data['targetApps']);
      final visibleToFabricator = _isVisibleToFabricator(targetApps);
      if (!visibleToFabricator) {
        continue;
      }

      final title = (data['title'] ?? '').toString().trim();
      final galleryUris = collectFirestoreImageUris(data);
      final hero = heroAndFallbackForGalleryTile(data, galleryUris);
      final imageUrl = hero.displayUri;
      if (imageUrl.isEmpty) continue;
      final category = (data['category'] ?? '').toString().trim();
      final subCategory = (data['subCategory'] ?? '').toString().trim();
      final categoryId = (data['categoryId'] ?? '').toString().trim();
      final subCategoryId = (data['subCategoryId'] ?? '').toString().trim();
      final allTags = _mergeTagsForSearch(data);
      final rawTags = _readStringList(data['tags']);
      if (inspirationRowIsArchitectureCategory(
        category: category,
        categoryId: categoryId,
        subCategory: subCategory,
        subCategoryId: subCategoryId,
        allTags: allTags,
      )) {
        continue;
      }

      out.add(
        InspirationProduct(
          id: doc.id,
          title: title.isEmpty
              ? 'Design ${doc.id.length >= 6 ? doc.id.substring(0, 6) : doc.id}'
              : title,
          imageUrl: imageUrl,
          category: category,
          subcategory: subCategory,
          categoryId: categoryId,
          subCategoryId: subCategoryId,
          allTags: allTags,
          tag: rawTags.isNotEmpty
              ? rawTags.first
              : (data['tag'] ?? '').toString().trim(),
          displayTags: rawTags,
          description: (data['description'] ?? '').toString().trim(),
          galleryImageUrls: galleryUris,
          productId: (data['productId'] ?? '').toString().trim(),
          fallbackImageUrl: hero.fallbackUri,
        ),
      );
    }
    _all = out;
    _lastLoadedAt = DateTime.now();
    if (out.isNotEmpty) {
      unawaited(
        FirestoreImagePrecache.warmUris(
          null,
          out.map((product) => product.imageUrl),
          limit: 20,
        ),
      );
    }
  }
}
