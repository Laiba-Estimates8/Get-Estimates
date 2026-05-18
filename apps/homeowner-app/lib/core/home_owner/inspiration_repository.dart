import 'package:app/core/home_owner/inspiration_gallery_active_query.dart';

/// Prefer Firestore `imageCode`, then common URL fields (mirrors
/// [resolveFirestoreImageUri] in presentation without a layer dependency).
String? _resolveInspirationImageUri(Map<String, dynamic> data) {
  final code = (data['imageCode'] ?? '').toString().trim();
  if (code.isNotEmpty) return code;
  for (final key in [
    'imageUrl',
    'photoUrl',
    'thumbnailUrl',
    'url',
    'image',
    'src',
    'previewUrl',
  ]) {
    final v = (data[key] ?? '').toString().trim();
    if (v.isNotEmpty) return v;
  }
  return null;
}

/// Homeowner-facing inspiration row for search and routing.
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
  });

  final String id;
  final String title;
  final String imageUrl;
  final String category;
  final String subcategory;
  final String categoryId;
  final String subCategoryId;
  final List<String> allTags;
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

  static List<InspirationProduct> get all => List.unmodifiable(_all);

  static void replaceAll(List<InspirationProduct> products) {
    _all = List<InspirationProduct>.from(products);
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
      final imageUrl = _resolveInspirationImageUri(data) ?? '';
      final category = (data['category'] ?? '').toString().trim();
      final subCategory = (data['subCategory'] ?? '').toString().trim();
      final categoryId = (data['categoryId'] ?? '').toString().trim();
      final subCategoryId = (data['subCategoryId'] ?? '').toString().trim();
      final allTags = _mergeTagsForSearch(data);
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
        ),
      );
    }
    _all = out;
  }
}
