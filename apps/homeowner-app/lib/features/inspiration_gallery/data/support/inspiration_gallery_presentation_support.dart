import 'dart:async' show unawaited;

import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/core/images/firestore_preview_aspect_ratio.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_data_source.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_session_repository.dart';
import 'package:app/features/inspiration_gallery/domain/support/inspiration_user_visible_tags.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:flutter/material.dart';

class InspirationDocumentRecord {
  const InspirationDocumentRecord({required this.id, required this.data});

  final String id;
  final Map<String, dynamic> data;
}

typedef ActiveInspirationDocumentSet = ({
  List<InspirationDocumentRecord> galleryDocs,
  List<InspirationDocumentRecord> productDocs,
});

const double inspirationPortraitPreviewAspectRatio =
    kPortraitPreviewAspectRatio;
const double inspirationSquarePreviewAspectRatio = kSquarePreviewAspectRatio;

class HomeownerInspirationCarouselItem {
  const HomeownerInspirationCarouselItem({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.fallbackImageUrl = '',
    this.galleryImageUrls = const <String>[],
    this.architectureImageKinds = const <String>[],
    this.architectureLayoutLocked = const <bool>[],
    this.displayTags = const <String>[],
    this.description = '',
    this.productId = '',
  });

  final String id;
  final String title;
  final String imageUrl;
  final String fallbackImageUrl;
  final List<String> galleryImageUrls;
  final List<String> architectureImageKinds;
  final List<bool> architectureLayoutLocked;
  final List<String> displayTags;
  final String description;
  final String productId;
}

Future<ActiveInspirationDocumentSet> fetchActiveInspirationDocumentSet({
  bool forceRefresh = false,
}) async {
  final sources = await fetchActiveInspirationSources(
    forceRefresh: forceRefresh,
  );
  return (
    galleryDocs: [
      for (final doc in sources.galleryDocs)
        InspirationDocumentRecord(id: doc.id, data: doc.data()),
    ],
    productDocs: [
      for (final doc in sources.productDocs)
        InspirationDocumentRecord(id: doc.id, data: doc.data()),
    ],
  );
}

Future<Map<String, dynamic>?> fetchInspirationGalleryDocumentData(
  String designId,
) async {
  final snap = await FirebaseFirestore.instance
      .collection('inspiration_gallery')
      .doc(designId)
      .get();
  return snap.data();
}

Future<Map<String, dynamic>?> fetchInspirationProductDocumentData(
  String productId,
) async {
  final snap = await FirebaseFirestore.instance
      .collection('products')
      .doc(productId)
      .get();
  return snap.data();
}

bool isInspirationGalleryFailedPrecondition(Object error) =>
    error is FirebaseException && error.code == 'failed-precondition';

bool isInspirationGalleryAccessDenied(Object error) =>
    error is FirebaseException &&
    (error.code == 'permission-denied' || error.code == 'unauthenticated');

Future<void> reportInspirationGalleryLoadError(
  Object error,
  StackTrace stackTrace, {
  required bool forceRefresh,
}) {
  return reportAppError(
    screenName: 'HomeOwnerInspirationGalleryPage',
    operation: 'loadInspirationGallery',
    errorCategory: 'InspirationGalleryLoadError',
    message: 'Inspiration gallery load failed',
    error: error,
    stackTrace: stackTrace,
    severity: ErrorSeverity.medium,
    context: {'forceRefresh': forceRefresh},
  );
}

Future<void> warmInspirationGalleryUris(
  BuildContext? context,
  Iterable<String> uris, {
  int limit = 30,
  double? logicalTileSize,
}) {
  if (logicalTileSize == null) {
    return FirestoreImagePrecache.warmUris(context, uris, limit: limit);
  }
  return FirestoreImagePrecache.warmUris(
    context,
    uris,
    limit: limit,
    logicalTileSize: logicalTileSize,
  );
}

Future<void> warmInspirationGalleryWindow(
  BuildContext context,
  List<String> uris, {
  required int centerIndex,
  int ahead = 2,
  int behind = 1,
  double? logicalTileSize,
}) {
  if (logicalTileSize == null) {
    return FirestoreImagePrecache.warmWindow(
      context,
      uris,
      centerIndex: centerIndex,
      ahead: ahead,
      behind: behind,
    );
  }
  return FirestoreImagePrecache.warmWindow(
    context,
    uris,
    centerIndex: centerIndex,
    ahead: ahead,
    behind: behind,
    logicalTileSize: logicalTileSize,
  );
}

Future<double> resolveInspirationPreviewAspectRatio(
  String uri, {
  String fallbackUri = '',
}) {
  return resolveFirestorePreviewAspectRatio(uri, fallbackUri: fallbackUri);
}

List<String> collectInspirationGalleryImageUris(Map<String, dynamic> data) =>
    collectFirestoreImageUris(data);

String? resolveInspirationPrimaryImageUri(Map<String, dynamic> data) =>
    resolveFirestoreImageUri(data);

bool isInspirationResizedThumbnailUri(String uri) =>
    isFirestoreResizedThumbnailUri(uri);

List<T> interleaveInspirationCategoryItems<T>(
  Iterable<T> items,
  String Function(T item) categoryKey,
) => interleaveInspirationGalleryByCategory(items, categoryKey);

Future<String?> resolveInspirationLinkedProductId({
  required String designId,
}) async {
  if (designId.trim().isEmpty) return null;
  final data = await fetchInspirationGalleryDocumentData(designId);
  final productId = (data?['productId'] ?? '').toString().trim();
  return productId.isEmpty ? null : productId;
}

Future<List<String>> fetchHomeownerInspirationCarouselSlideUris() async {
  final items = await fetchHomeownerInspirationCarouselItems();
  return items
      .map((item) => item.imageUrl)
      .where((url) => url.isNotEmpty)
      .toList(growable: false);
}

Future<List<HomeownerInspirationCarouselItem>>
fetchHomeownerInspirationCarouselItems() async {
  final sources = await fetchActiveInspirationDocumentSet();
  final docs = [...sources.galleryDocs, ...sources.productDocs];
  final items = docs
      .where((doc) {
        final data = doc.data;
        final targetApps = data['targetApps'];
        if (targetApps is! List) return true;
        final normalized = targetApps
            .map((e) => e.toString().trim().toLowerCase())
            .where((e) => e.isNotEmpty)
            .toSet();
        if (normalized.isNotEmpty && !normalized.contains('homeowner')) {
          return false;
        }
        final categoryId = (data['categoryId'] ?? '').toString().trim();
        final tags = data['tags'] is List
            ? (data['tags'] as List)
                  .map((e) => e.toString().trim())
                  .where((e) => e.isNotEmpty)
                  .toList()
            : <String>[];
        return !inspirationRowIsArchitectureCategory(
          categoryId: categoryId,
          allTags: tags,
        );
      })
      .map((doc) {
        final data = doc.data;
        final galleryUris = collectInspirationGalleryImageUris(data);
        final hero = InspirationRepository.heroAndFallbackForGalleryTile(
          data,
          galleryUris,
        );
        final fullSizeUri = hero.fallbackUri.trim();
        final imageUrl = fullSizeUri.isNotEmpty
            ? fullSizeUri
            : hero.displayUri.trim();
        final rawTags = data['tags'] is List
            ? (data['tags'] as List)
                  .map((e) => e.toString().trim())
                  .where((e) => e.isNotEmpty)
                  .toList(growable: false)
            : const <String>[];
        final architectureKinds = data['architectureImageKinds'] is List
            ? (data['architectureImageKinds'] as List)
                  .map((e) => e.toString().trim().toLowerCase())
                  .where((e) => e.isNotEmpty)
                  .toList(growable: false)
            : const <String>[];
        final productId = (data['productId'] ?? '').toString().trim();
        final title = (data['title'] ?? data['name'] ?? '').toString().trim();
        return HomeownerInspirationCarouselItem(
          id: doc.id,
          title: title.isEmpty
              ? 'Design ${doc.id.length >= 6 ? doc.id.substring(0, 6) : doc.id}'
              : title,
          imageUrl: imageUrl,
          fallbackImageUrl: hero.fallbackUri.trim(),
          galleryImageUrls: galleryUris,
          architectureImageKinds: architectureKinds,
          architectureLayoutLocked: data['architectureLayoutLocked'] is List
              ? (data['architectureLayoutLocked'] as List)
                    .map(
                      (e) =>
                          e == true || e == 1 || e == 'true' || e == '1',
                    )
                    .toList(growable: false)
              : const <bool>[],
          displayTags: inspirationUserVisibleTags(rawTags),
          description: (data['description'] ?? '').toString().trim(),
          productId: productId.isNotEmpty
              ? productId
              : (sources.productDocs.any((p) => p.id == doc.id) ? doc.id : ''),
        );
      })
      .where((item) => item.imageUrl.isNotEmpty)
      .fold<Map<String, HomeownerInspirationCarouselItem>>(
        <String, HomeownerInspirationCarouselItem>{},
        (map, item) {
          map.putIfAbsent(item.id, () => item);
          return map;
        },
      )
      .values
      .toList(growable: false);

  return items;
}

void warmHomeownerInspirationRepositoryImages() {
  if (InspirationRepository.all.isEmpty) return;
  unawaited(
    FirestoreImagePrecache.warmUris(
      null,
      InspirationRepository.all.map((product) => product.imageUrl),
      limit: 20,
    ),
  );
}
