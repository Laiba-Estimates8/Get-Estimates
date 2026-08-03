import 'dart:convert';

import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_gallery_item.dart';
import 'package:app/features/inspiration_gallery/domain/support/fabricator_category_tag_contract.dart';

class InspirationGalleryItemModel {
  const InspirationGalleryItemModel({
    required this.id,
    required this.title,
    required this.tag,
    required this.allTags,
    required this.displayTags,
    required this.description,
    required this.descriptionHtml,
    required this.category,
    required this.categoryId,
    required this.subCategory,
    required this.subCategoryId,
    required this.imageUrl,
    required this.fallbackImageUrl,
    required this.galleryImageUrls,
    required this.productId,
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

  InspirationGalleryItem toEntity() {
    return InspirationGalleryItem(
      id: id,
      title: title,
      tag: tag,
      allTags: allTags,
      displayTags: displayTags,
      description: description,
      descriptionHtml: descriptionHtml,
      category: category,
      categoryId: categoryId,
      subCategory: subCategory,
      subCategoryId: subCategoryId,
      imageUrl: imageUrl,
      fallbackImageUrl: fallbackImageUrl,
      galleryImageUrls: galleryImageUrls,
      productId: productId,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'tag': tag,
      'allTags': allTags,
      'displayTags': displayTags,
      'description': description,
      'descriptionHtml': descriptionHtml,
      'category': category,
      'categoryId': categoryId,
      'subCategory': subCategory,
      'subCategoryId': subCategoryId,
      'imageUrl': imageUrl,
      'fallbackImageUrl': fallbackImageUrl,
      'galleryImageUrls': galleryImageUrls,
      'productId': productId,
    };
  }

  static InspirationGalleryItemModel fromJson(Map<String, dynamic> json) {
    List<String> readStringList(dynamic value) {
      if (value is! List) return const <String>[];
      return value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
    }

    return InspirationGalleryItemModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      tag: (json['tag'] ?? '').toString(),
      allTags: readStringList(json['allTags']),
      displayTags: readStringList(json['displayTags']),
      description: (json['description'] ?? '').toString(),
      descriptionHtml: (json['descriptionHtml'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      categoryId: (json['categoryId'] ?? '').toString(),
      subCategory: (json['subCategory'] ?? '').toString(),
      subCategoryId: (json['subCategoryId'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      fallbackImageUrl: (json['fallbackImageUrl'] ?? '').toString(),
      galleryImageUrls: readStringList(json['galleryImageUrls']),
      productId: (json['productId'] ?? '').toString(),
    );
  }

  static List<InspirationGalleryItemModel> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) {
      return const <InspirationGalleryItemModel>[];
    }
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const <InspirationGalleryItemModel>[];
    return decoded
        .whereType<Map>()
        .map((item) => fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  static String encodeList(List<InspirationGalleryItemModel> items) {
    return jsonEncode(
      items.map((item) => item.toJson()).toList(growable: false),
    );
  }
}

bool isInspirationUserVisibleTag(String raw) {
  final tag = raw.trim();
  if (tag.isEmpty) return false;
  if (tag.contains(':') || tag.contains('：')) return false;

  final lower = tag.toLowerCase();
  const hiddenPrefixes = <String>[
    'home_category',
    'exterior_plot',
    'window_type',
    'window_glazing',
    'window_panels',
    'window_mesh',
    'window_fly_mesh',
    'georgian_bar',
    'georgian_bar_design',
    'wardrobe_subcat',
    'wardrobe_flow',
    'ceiling_room',
    'space_room',
    'railings_line',
    'pillar',
  ];
  for (final prefix in hiddenPrefixes) {
    if (lower == prefix || lower.startsWith('$prefix:')) return false;
  }
  return true;
}

List<String> inspirationUserVisibleTags(Iterable<String> tags) {
  final out = <String>[];
  for (final raw in tags) {
    final tag = raw.trim();
    if (!isInspirationUserVisibleTag(tag)) continue;
    if (!out.contains(tag)) out.add(tag);
  }
  return out;
}

({String displayUri, String fallbackUri}) heroAndFallbackForGalleryTile(
  Map<String, dynamic> data,
  List<String> galleryUris,
) {
  final thumb = (data['thumbnailUrl'] ?? '').toString().trim();
  final fullSize = galleryUris.isNotEmpty ? galleryUris.first : '';
  if (thumb.isNotEmpty && thumb != fullSize) {
    return (displayUri: thumb, fallbackUri: fullSize);
  }
  return (displayUri: fullSize, fallbackUri: '');
}

InspirationGalleryItemModel? mapInspirationGalleryDocument(
  Map<String, dynamic> data, {
  required String documentId,
  required bool isProductDocument,
}) {
  List<String> readStringList(dynamic value) {
    if (value is! List) return const <String>[];
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  bool isVisibleToFabricator(List<String> rawTargetApps) {
    final targets = rawTargetApps
        .map((item) => item.trim().toLowerCase())
        .where((item) => item.isNotEmpty)
        .toSet();
    if (targets.isEmpty) return true;
    return targets.contains('fabricator') || targets.contains('homeowner');
  }

  List<String> collectAllTags(Map<String, dynamic> row) {
    final fromList = readStringList(row['tags']);
    final searchKeywords = readStringList(row['searchKeywords']);
    final categoryTags = readStringList(row['categoryTags']);
    final displayTags = readStringList(row['displayTags']);
    final singleTag = (row['tag'] ?? '').toString().trim();
    final category = (row['category'] ?? '').toString().trim();
    final sub = (row['subCategory'] ?? '').toString().trim();
    final merged = <String>{
      ...fromList,
      ...searchKeywords,
      ...categoryTags,
      ...displayTags,
      if (singleTag.isNotEmpty) singleTag,
      if (category.isNotEmpty) category,
      if (sub.isNotEmpty) sub,
    };
    final categoryId = (row['categoryId'] ?? '').toString().trim();
    final subCategoryId = (row['subCategoryId'] ?? '').toString().trim();
    final materialId = (row['materialId'] ?? '').toString().trim();
    if (materialId.isNotEmpty) {
      merged.add(materialId);
    }
    merged.addAll(
      FabricatorCategoryTagContract.derivedTags(
        categoryId: categoryId,
        subCategoryId: subCategoryId,
      ),
    );
    return merged.toList(growable: false);
  }

  String extractPrimaryTag(List<String> allTags, List<String> rawTags) {
    for (final tag in allTags) {
      if (isInspirationUserVisibleTag(tag)) return tag;
    }
    final visible = inspirationUserVisibleTags(rawTags);
    if (visible.isNotEmpty) return visible.first;
    final subCategory = (data['subCategory'] ?? '').toString().trim();
    if (subCategory.isNotEmpty) return subCategory;
    final category = (data['category'] ?? '').toString().trim();
    if (category.isNotEmpty) return category;
    return 'General';
  }

  final targetApps = readStringList(data['targetApps']);
  if (!isVisibleToFabricator(targetApps)) {
    return null;
  }

  final title = (data['title'] ?? data['name'] ?? '').toString().trim();
  final galleryImageUrls = collectFirestoreImageUris(data);
  final hero = heroAndFallbackForGalleryTile(data, galleryImageUrls);
  final imageUrl = hero.displayUri.trim();
  if (imageUrl.isEmpty) {
    return null;
  }

  final category = (data['category'] ?? '').toString().trim();
  final rawCategoryId = (data['categoryId'] ?? '').toString().trim();
  final subCategory = (data['subCategory'] ?? '').toString().trim();
  final subCategoryId = (data['subCategoryId'] ?? '').toString().trim();
  final categoryId = FabricatorCategoryTagContract.promotedRouteId(
    rawCategoryId,
    subCategoryId,
  );
  final allTags = collectAllTags(data);
  final categoryTags = readStringList(data['categoryTags']);
  final compatibilityDisplayTags = readStringList(data['displayTags']);
  final legacyDisplayTags = readStringList(data['tags']);
  final displayTags = inspirationUserVisibleTags(
    categoryTags.isNotEmpty
        ? categoryTags
        : compatibilityDisplayTags.isNotEmpty
        ? compatibilityDisplayTags
        : legacyDisplayTags,
  );

  return InspirationGalleryItemModel(
    id: isProductDocument ? 'product:$documentId' : documentId,
    title: title.isEmpty
        ? '${isProductDocument ? 'Product' : 'Design'} ${documentId.substring(0, documentId.length >= 6 ? 6 : documentId.length)}'
        : title,
    tag: extractPrimaryTag(allTags, displayTags),
    allTags: allTags,
    displayTags: displayTags,
    description: (data['description'] ?? '').toString().trim(),
    descriptionHtml:
        (data['descriptionHtml'] ??
                data['description_html'] ??
                data['htmlDescription'] ??
                '')
            .toString()
            .trim(),
    category: category,
    categoryId: categoryId,
    subCategory: subCategory,
    subCategoryId: subCategoryId,
    imageUrl: imageUrl,
    fallbackImageUrl: hero.fallbackUri.trim(),
    galleryImageUrls: galleryImageUrls,
    productId: isProductDocument
        ? documentId
        : (data['productId'] ?? '').toString().trim(),
  );
}
