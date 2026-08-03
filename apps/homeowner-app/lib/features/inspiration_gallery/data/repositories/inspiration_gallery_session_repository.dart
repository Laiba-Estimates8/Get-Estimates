import 'dart:async' show unawaited;

import 'package:app/shared/models/home_owner_category_map.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_data_source.dart';
import 'package:app/features/inspiration_gallery/domain/support/homeowner_category_tag_contract.dart';
import 'package:app/features/inspiration_gallery/domain/support/inspiration_user_visible_tags.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

  static List<String> readStringList(dynamic value) {
    if (value is! List) {
      return const <String>[];
    }
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static List<bool> readBoolList(dynamic value) {
    if (value is! List) {
      return const <bool>[];
    }
    return value
        .map(
          (item) => item == true || item == 1 || item == 'true' || item == '1',
        )
        .toList(growable: false);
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
  static ({String displayUri, String fallbackUri})
  heroAndFallbackForGalleryTile(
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

  static List<String> mergeTagsForSearch(
    Map<String, dynamic> data, {
    String categoryId = '',
    String subCategoryId = '',
  }) {
    final fromList = readStringList(data['tags']);
    final searchKeywords = readStringList(data['searchKeywords']);
    final categoryTags = readStringList(data['categoryTags']);
    final displayTags = readStringList(data['displayTags']);
    final singleTag = (data['tag'] ?? '').toString().trim();
    final category = (data['category'] ?? '').toString().trim();
    final sub = (data['subCategory'] ?? '').toString().trim();
    return {
      ...fromList,
      ...searchKeywords,
      ...categoryTags,
      ...displayTags,
      if (singleTag.isNotEmpty) singleTag,
      if (category.isNotEmpty) category,
      if (sub.isNotEmpty) sub,
      ...HomeownerCategoryTagContract.derivedTags(
        categoryId: categoryId,
        subCategoryId: subCategoryId,
      ),
    }.toList();
  }

  static List<String> readDisplayTags(Map<String, dynamic> data) {
    final categoryTags = readStringList(data['categoryTags']);
    final compatibilityTags = readStringList(data['displayTags']);
    final legacyTags = readStringList(data['tags']);
    return inspirationUserVisibleTags(
      categoryTags.isNotEmpty
          ? categoryTags
          : compatibilityTags.isNotEmpty
          ? compatibilityTags
          : legacyTags,
    );
  }

  static String slugifyFirestoreValue(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll('&', 'and')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  static String normalizeCategoryId(Map<String, dynamic> data) {
    final rawId = (data['categoryId'] ?? '').toString().trim();
    final rawCategory = (data['category'] ?? '').toString().trim();
    final id = slugifyFirestoreValue(rawId);
    final category = slugifyFirestoreValue(rawCategory);

    if (const {'grill', 'grills'}.contains(id) ||
        const {'grill', 'grills'}.contains(category)) {
      return 'safety_grills';
    }

    if (HomeOwnerCategoryMap.isRailingsGrillsHubCategoryId(id) ||
        HomeOwnerCategoryMap.isRailingsGrillsHubCategoryId(category) ||
        category == 'railings_and_grills') {
      return HomeOwnerCategoryMap.railingsGrillsHubCategoryId;
    }
    if (id == 'wardrobe_and_panels' || category == 'wardrobe_and_panels') {
      return 'wardrobe_panels';
    }
    if (id == 'doors_and_gate' || category == 'doors_and_gate') {
      return 'doors_gate';
    }
    if (id == 'window') return 'windows';
    if (category == 'window') return 'windows';
    if (id.isNotEmpty) return id;
    return category;
  }

  static String normalizeSubCategoryId(
    Map<String, dynamic> data,
    String categoryId,
  ) {
    final rawId = (data['subCategoryId'] ?? '').toString().trim();
    final rawSubCategory = (data['subCategory'] ?? '').toString().trim();
    final id = slugifyFirestoreValue(rawId);
    final subCategory = slugifyFirestoreValue(rawSubCategory);

    if (categoryId == 'ceilings' || categoryId == 'space_designer') {
      const roomMap = {
        'kitchen': 'kitchen',
        'living_room': 'living_room',
        'livingroom': 'living_room',
        'bedroom': 'bedroom',
        'home_office': 'home_office',
        'bathroom': 'bathroom',
        'dining_room': 'dining_room',
        'diningroom': 'dining_room',
        'study_room': 'study_room',
        'studyroom': 'study_room',
        'restaurant': 'restaurant',
        'gaming_room': 'gaming_room',
        'gamingroom': 'gaming_room',
        'office': 'office',
        'attic': 'attic',
        'toilet': 'toilet',
      };
      final room = id.isNotEmpty ? id : subCategory;
      return roomMap[room] ?? room;
    }

    final value = id.isNotEmpty ? id : subCategory;
    switch (value) {
      case 'main_gate':
      case 'entrance_door':
      case 'room_door':
      case 'sliding_window':
      case 'open_hinged_window':
      case 'fixed_window':
      case 'kitchen_wardrobe':
      case 'clothing_wardrobe':
      case 'aluminum_panel':
      case 'railings':
      case 'safety_grills':
        return value;
      default:
        return value;
    }
  }

  static Iterable<InspirationProduct> _mapDocsToProducts(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs, {
    required bool skipArchitectureRows,
    required String Function(String docId) buildId,
    required String Function(Map<String, dynamic> data, String docId)
    buildProductId,
    required String fallbackLabel,
  }) sync* {
    for (final doc in docs) {
      final data = doc.data();
      final targetApps = readStringList(data['targetApps']);
      final visibleToHomeowner =
          targetApps.isEmpty || targetApps.contains('homeowner');
      if (!visibleToHomeowner) continue;

      final title = (data['title'] ?? data['name'] ?? '').toString().trim();
      final galleryUris = collectFirestoreImageUris(data);
      final hero = heroAndFallbackForGalleryTile(data, galleryUris);
      final imageUrl = hero.displayUri;
      if (imageUrl.isEmpty) continue;

      final category = (data['category'] ?? '').toString().trim();
      final subCategory = (data['subCategory'] ?? '').toString().trim();
      final categoryId = normalizeCategoryId(data);
      final subCategoryId = normalizeSubCategoryId(data, categoryId);
      final allTags = mergeTagsForSearch(
        data,
        categoryId: categoryId,
        subCategoryId: subCategoryId,
      );
      if (skipArchitectureRows &&
          inspirationRowIsArchitectureCategory(
            categoryId: categoryId,
            allTags: allTags,
          )) {
        continue;
      }

      yield InspirationProduct(
        id: buildId(doc.id),
        title: title.isEmpty
            ? '$fallbackLabel ${doc.id.length >= 6 ? doc.id.substring(0, 6) : doc.id}'
            : title,
        imageUrl: imageUrl,
        category: category,
        subcategory: subCategory,
        categoryId: categoryId,
        subCategoryId: subCategoryId,
        allTags: allTags,
        tag: subCategory.isNotEmpty ? subCategory : category,
        displayTags: readDisplayTags(data),
        description: (data['descriptionText'] ?? data['description'] ?? '')
            .toString()
            .trim(),
        galleryImageUrls: galleryUris,
        productId: buildProductId(data, doc.id),
        fallbackImageUrl: hero.fallbackUri,
      );
    }
  }

  static Future<void> refreshFromFirestore() async {
    final sources = await fetchActiveInspirationSources();
    final galleryItems = _mapDocsToProducts(
      sources.galleryDocs,
      skipArchitectureRows: true,
      buildId: (docId) => docId,
      buildProductId: (data, _) => (data['productId'] ?? '').toString().trim(),
      fallbackLabel: 'Design',
    ).toList();
    final seenProductIds = galleryItems
        .map((item) => item.productId.trim())
        .where((id) => id.isNotEmpty)
        .toSet();
    final productItems = _mapDocsToProducts(
      sources.productDocs,
      skipArchitectureRows: true,
      buildId: (docId) => 'product:$docId',
      buildProductId: (_, docId) => docId,
      fallbackLabel: 'Product',
    ).where((item) => !seenProductIds.contains(item.productId)).toList();
    final out = <InspirationProduct>[...galleryItems, ...productItems];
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
