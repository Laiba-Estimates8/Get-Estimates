import 'dart:async' show unawaited;
<<<<<<< HEAD
=======
import 'dart:convert';
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2

import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/images/firestore_image_uris.dart';
import 'package:app/core/images/firestore_preview_aspect_ratio.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_data_source.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_session_repository.dart';
import 'package:app/features/inspiration_gallery/presentation/support/homeowner_inspiration_gallery_feature_access.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:flutter/material.dart';
<<<<<<< HEAD
=======
import 'package:shared_preferences/shared_preferences.dart';
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2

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

class HomeownerInspirationCarouselPage {
  const HomeownerInspirationCarouselPage({
    required this.items,
    required this.totalCount,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<HomeownerInspirationCarouselItem> items;
  final int totalCount;
  final String nextCursor;
  final bool hasMore;
}

<<<<<<< HEAD
=======
const _homeownerCarouselCacheKey = 'inspiration.homeownerCarousel.v1';
const _homeownerCarouselCacheTtl = Duration(minutes: 5);
Future<void>? _homeownerCarouselRefresh;

>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
Future<HomeownerInspirationCarouselPage> fetchHomeownerInspirationCarouselPage({
  String cursor = '',
  int pageSize = 10,
}) async {
<<<<<<< HEAD
=======
  if (cursor.isEmpty) {
    final cached = await _loadCachedHomeownerCarouselPage();
    if (cached != null) {
      if (DateTime.now().difference(cached.savedAt) >
          _homeownerCarouselCacheTtl) {
        unawaited(_refreshCachedHomeownerCarouselPage(pageSize));
      }
      return cached.page;
    }
  }
  return _fetchRemoteHomeownerInspirationCarouselPage(
    cursor: cursor,
    pageSize: pageSize,
  );
}

Future<HomeownerInspirationCarouselPage>
_fetchRemoteHomeownerInspirationCarouselPage({
  required String cursor,
  required int pageSize,
}) async {
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
  try {
    final result = await FirebaseFunctions.instance
        .httpsCallable('listInspirationFeed')
        .call(<String, Object?>{
          'surface': 'homeowner_carousel',
          'pageSize': pageSize,
          if (cursor.isNotEmpty) 'cursor': cursor,
        });
    final data = Map<String, dynamic>.from(result.data as Map);
    final rawItems = (data['items'] as List? ?? const <Object>[]);
    final items = rawItems
        .map((raw) {
          final row = Map<String, dynamic>.from(raw as Map);
          return HomeownerInspirationCarouselItem(
            id: (row['id'] ?? '').toString(),
            title: (row['title'] ?? '').toString(),
            imageUrl: (row['thumbnailUrl'] ?? '').toString().trim(),
            fallbackImageUrl: (row['fallbackImageUrl'] ?? '').toString().trim(),
            galleryImageUrls: (row['galleryImageUrls'] as List? ?? const [])
                .map((value) => value.toString())
                .toList(growable: false),
            displayTags: (row['displayTags'] as List? ?? const [])
                .map((value) => value.toString())
                .toList(growable: false),
            description: (row['description'] ?? '').toString(),
            productId: (row['productId'] ?? '').toString(),
          );
        })
        .where((item) => item.imageUrl.isNotEmpty)
        .toList(growable: false);
<<<<<<< HEAD
    return HomeownerInspirationCarouselPage(
=======
    final page = HomeownerInspirationCarouselPage(
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
      items: items,
      totalCount: (data['totalCount'] as num?)?.toInt() ?? items.length,
      nextCursor: (data['nextCursor'] ?? '').toString(),
      hasMore: data['hasMore'] == true,
    );
<<<<<<< HEAD
=======
    if (cursor.isEmpty) await _saveCachedHomeownerCarouselPage(page);
    return page;
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
  } catch (_) {
    final all = await fetchHomeownerInspirationCarouselItems();
    final offset = int.tryParse(cursor) ?? 0;
    final end = (offset + pageSize).clamp(0, all.length);
    final items = offset >= all.length
        ? const <HomeownerInspirationCarouselItem>[]
        : all.sublist(offset, end);
<<<<<<< HEAD
    return HomeownerInspirationCarouselPage(
=======
    final page = HomeownerInspirationCarouselPage(
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
      items: items,
      totalCount: all.length,
      nextCursor: end.toString(),
      hasMore: end < all.length,
    );
<<<<<<< HEAD
  }
}

=======
    if (cursor.isEmpty) await _saveCachedHomeownerCarouselPage(page);
    return page;
  }
}

Future<void> _refreshCachedHomeownerCarouselPage(int pageSize) async {
  final existing = _homeownerCarouselRefresh;
  if (existing != null) return existing;
  final refresh = _fetchRemoteHomeownerInspirationCarouselPage(
    cursor: '',
    pageSize: pageSize,
  ).then<void>((_) {});
  _homeownerCarouselRefresh = refresh;
  try {
    await refresh;
  } finally {
    if (identical(_homeownerCarouselRefresh, refresh)) {
      _homeownerCarouselRefresh = null;
    }
  }
}

Future<({HomeownerInspirationCarouselPage page, DateTime savedAt})?>
_loadCachedHomeownerCarouselPage() async {
  final preferences = await SharedPreferences.getInstance();
  final raw = preferences.getString(_homeownerCarouselCacheKey);
  if (raw == null || raw.isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    final data = Map<String, dynamic>.from(decoded);
    final items = (data['items'] as List? ?? const <Object>[])
        .whereType<Map>()
        .map((item) => _homeownerCarouselItemFromJson(item))
        .where((item) => item.id.isNotEmpty && item.imageUrl.isNotEmpty)
        .toList(growable: false);
    final savedAtMs = (data['savedAtMs'] as num?)?.toInt();
    if (items.isEmpty || savedAtMs == null) return null;
    return (
      page: HomeownerInspirationCarouselPage(
        items: items,
        totalCount: (data['totalCount'] as num?)?.toInt() ?? items.length,
        nextCursor: (data['nextCursor'] ?? '').toString(),
        hasMore: data['hasMore'] == true,
      ),
      savedAt: DateTime.fromMillisecondsSinceEpoch(savedAtMs),
    );
  } catch (_) {
    return null;
  }
}

Future<void> _saveCachedHomeownerCarouselPage(
  HomeownerInspirationCarouselPage page,
) async {
  if (page.items.isEmpty) return;
  final preferences = await SharedPreferences.getInstance();
  await preferences.setString(
    _homeownerCarouselCacheKey,
    jsonEncode(<String, Object?>{
      'items': page.items.map(_homeownerCarouselItemToJson).toList(),
      'totalCount': page.totalCount,
      'nextCursor': page.nextCursor,
      'hasMore': page.hasMore,
      'savedAtMs': DateTime.now().millisecondsSinceEpoch,
    }),
  );
}

Map<String, Object?> _homeownerCarouselItemToJson(
  HomeownerInspirationCarouselItem item,
) => <String, Object?>{
  'id': item.id,
  'title': item.title,
  'imageUrl': item.imageUrl,
  'fallbackImageUrl': item.fallbackImageUrl,
  'galleryImageUrls': item.galleryImageUrls,
  'architectureImageKinds': item.architectureImageKinds,
  'architectureLayoutLocked': item.architectureLayoutLocked,
  'displayTags': item.displayTags,
  'description': item.description,
  'productId': item.productId,
};

HomeownerInspirationCarouselItem _homeownerCarouselItemFromJson(Map raw) {
  final data = Map<String, dynamic>.from(raw);
  List<String> strings(Object? value) => (value as List? ?? const <Object>[])
      .map((item) => item.toString())
      .toList(growable: false);
  return HomeownerInspirationCarouselItem(
    id: (data['id'] ?? '').toString(),
    title: (data['title'] ?? '').toString(),
    imageUrl: (data['imageUrl'] ?? '').toString(),
    fallbackImageUrl: (data['fallbackImageUrl'] ?? '').toString(),
    galleryImageUrls: strings(data['galleryImageUrls']),
    architectureImageKinds: strings(data['architectureImageKinds']),
    architectureLayoutLocked:
        (data['architectureLayoutLocked'] as List? ?? const <Object>[])
            .map((value) => value == true)
            .toList(growable: false),
    displayTags: strings(data['displayTags']),
    description: (data['description'] ?? '').toString(),
    productId: (data['productId'] ?? '').toString(),
  );
}

>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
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
  final cached =
      await HomeownerInspirationGalleryFeatureAccess.findCachedSourcePayloadByDesignId(
        designId,
      );
  if (cached != null) {
    return cached;
  }
  final snap = await FirebaseFirestore.instance
      .collection('inspiration_gallery')
      .doc(designId)
      .get();
  return snap.data();
}

Future<Map<String, dynamic>?> fetchInspirationProductDocumentData(
  String productId,
) async {
  final cached =
      await HomeownerInspirationGalleryFeatureAccess.findCachedSourcePayloadByProductId(
        productId,
      );
  if (cached != null) {
    return cached;
  }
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
  var items =
      await HomeownerInspirationGalleryFeatureAccess.getCachedGalleryItems();
  if (items.isEmpty) {
    await HomeownerInspirationGalleryFeatureAccess.refreshGalleryItems();
    items =
        await HomeownerInspirationGalleryFeatureAccess.getCachedGalleryItems();
  }

  return items
      .where((item) => !item.isArchitecture)
      .map(
        (item) => HomeownerInspirationCarouselItem(
          id: item.localId,
          title: item.title,
          imageUrl: (item.heroImageUrl ?? item.fallbackImageUrl ?? '').trim(),
          fallbackImageUrl: (item.fallbackImageUrl ?? '').trim(),
          galleryImageUrls: item.galleryImageUrls,
          architectureImageKinds: item.architectureImageKinds,
          architectureLayoutLocked: item.architectureLayoutLocked,
          displayTags: item.displayTags,
          description: item.description,
          productId: (item.productId ?? '').trim(),
        ),
      )
      .where((item) => item.imageUrl.isNotEmpty)
      .toList(growable: false);
}

void warmHomeownerInspirationRepositoryImages() {
  if (InspirationRepository.all.isEmpty) return;
  unawaited(
    FirestoreImagePrecache.warmUris(
      null,
      InspirationRepository.all.map((product) => product.imageUrl),
      limit: 3,
    ),
  );
}
