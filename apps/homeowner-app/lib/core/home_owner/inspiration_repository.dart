import 'dart:async' show unawaited;

import 'package:app/core/home_owner/inspiration_gallery_active_query.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/images/firestore_image_uris.dart';

/// Homeowner-facing inspiration row for search, routing, and gallery session cache.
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

  /// Full-size URL used by the grid tile when [imageUrl] is a resized
  /// thumbnail that fails to load. Empty when [imageUrl] is already the
  /// full-size image.
  final String fallbackImageUrl;
}

/// Architecture listings are only browsable via Architecture → plot size → gallery.
bool inspirationRowIsArchitectureCategory({
  required String categoryId,
  required List<String> allTags,
}) {
  if (categoryId.toLowerCase().trim() == 'architecture') {
    return true;
  }
  return allTags.any(
    (t) => t.toLowerCase().trim().startsWith('exterior_plot:'),
  );
}

/// In-memory cache of inspiration gallery rows for the home search strip.
///
/// [refreshFromFirestore] loads independently; [replaceAll] syncs from the
/// gallery page after it parses Firestore documents.
class InspirationRepository {
  InspirationRepository._();

  static List<InspirationProduct> _all = const [];
  static DateTime? _lastLoadedAt;

  /// Matches [fetchActiveInspirationGalleryDocuments] doc cache TTL.
  static const sessionCacheTtl = Duration(minutes: 10);

  static List<InspirationProduct> get all => List.unmodifiable(_all);

  /// FIX 5: skip redundant Firestore fetch when gallery already hydrated this session.
  static bool get hasFreshSessionCache {
    if (_all.isEmpty || _lastLoadedAt == null) return false;
    return DateTime.now().difference(_lastLoadedAt!) < sessionCacheTtl;
  }

  static void replaceAll(List<InspirationProduct> products) {
    _all = List<InspirationProduct>.from(products);
    _lastLoadedAt = DateTime.now();
  }

  static List<String> _readStringList(dynamic value) {
    if (value is! List) {
      return const <String>[];
    }
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  /// FIX 6 groundwork: prefer [thumbnailUrl] for grid/network when admin sets it.
  static String heroUriForGalleryTile(
    Map<String, dynamic> data,
    List<String> galleryUris,
  ) => heroAndFallbackForGalleryTile(data, galleryUris).displayUri;

  /// FIX 6: returns the small `thumbnailUrl` for the grid plus a full-size
  /// `fallbackUri` to render if the thumbnail 404s (e.g. resize extension
  /// hasn't finished yet). When no real thumbnail exists, `fallbackUri` is
  /// empty so callers can skip the retry path.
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
      final visibleToHomeowner =
          targetApps.isEmpty || targetApps.contains('homeowner');
      if (!visibleToHomeowner) {
        continue;
      }

      final title = (data['title'] ?? '').toString().trim();
      final galleryUris = collectFirestoreImageUris(data);
      final hero = heroAndFallbackForGalleryTile(data, galleryUris);
      final imageUrl = hero.displayUri;
      // Skip docs with no resolvable image — prevents permanent grey tiles
      if (imageUrl.isEmpty) continue;
      final category = (data['category'] ?? '').toString().trim();
      final subCategory = (data['subCategory'] ?? '').toString().trim();
      final categoryId = (data['categoryId'] ?? '').toString().trim();
      final subCategoryId = (data['subCategoryId'] ?? '').toString().trim();
      final allTags = _mergeTagsForSearch(data);
      final rawTags = _readStringList(data['tags']);
      if (inspirationRowIsArchitectureCategory(
        categoryId: categoryId,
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
          out.map((p) => p.imageUrl),
          limit: 20,
        ),
      );
    }
  }
}
