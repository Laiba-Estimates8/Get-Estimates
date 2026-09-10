import 'dart:async';

import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_feed_surface.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:get_estimates_media/get_estimates_media.dart'
    show isCarouselThumbnailUri;

class InspirationFeedPageModel {
  const InspirationFeedPageModel({
    required this.items,
    required this.totalCount,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<InspirationGalleryItemModel> items;
  final int totalCount;
  final String nextCursor;
  final bool hasMore;
}

class InspirationGalleryRemoteDataSource {
  InspirationGalleryRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const Duration sessionCacheTtl = Duration(minutes: 5);
  static const Duration _fetchTimeout = Duration(seconds: 30);
  static const int _pageSize = 80;
  static const int _initialReadLimit = 80;

  List<InspirationGalleryItemModel>? _cachedItems;
  DateTime? _cachedItemsAt;
  Future<List<InspirationGalleryItemModel>>? _loadInFlight;

  Future<List<InspirationGalleryItemModel>> loadGallery({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh &&
        _cachedItems != null &&
        _cachedItemsAt != null &&
        DateTime.now().difference(_cachedItemsAt!) < sessionCacheTtl) {
      return _cachedItems!;
    }

    if (_loadInFlight != null) return _loadInFlight!;
    final load = _loadGalleryFromFirestore();
    _loadInFlight = load;
    try {
      return await load;
    } finally {
      if (identical(_loadInFlight, load)) _loadInFlight = null;
    }
  }

  /// Loads the same bounded first-paint slice used by the Homeowner gallery.
  /// The repository follows this with a complete paginated refresh.
  Future<List<InspirationGalleryItemModel>> loadGalleryPreview() async {
    final sourceDocs = await Future.wait([
      _fetchInitialDocuments('inspiration_gallery'),
      _fetchInitialDocuments('products'),
    ]);
    return _mergeSources(sourceDocs[0], sourceDocs[1]);
  }

  Future<InspirationFeedPageModel> loadCarouselPage({
    String cursor = '',
    int pageSize = 10,
    InspirationFeedSurface surface = InspirationFeedSurface.fabricator,
  }) async {
    final result = await FirebaseFunctions.instance
        .httpsCallable('listInspirationFeed')
        .call(<String, Object?>{
          'surface': surface.wireValue,
          'pageSize': pageSize,
          if (cursor.isNotEmpty) 'cursor': cursor,
        });
    final data = Map<String, dynamic>.from(result.data as Map);
    final items = (data['items'] as List? ?? const <Object>[])
        .map((raw) {
          final row = Map<String, dynamic>.from(raw as Map);
          row['thumbnailUrl'] = row['tileThumbnailUrl'] ?? row['thumbnailUrl'];
          if (!isCarouselThumbnailUri((row['thumbnailUrl'] ?? '').toString())) {
            return null;
          }
          row['fallbackImageUrl'] = '';
          row['previewImageUrl'] = row['thumbnailUrl'];
          return mapInspirationGalleryDocument(
            row,
            documentId: (row['id'] ?? '').toString(),
            isProductDocument: row['sourceKind'] == 'product',
          );
        })
        .whereType<InspirationGalleryItemModel>()
        .toList(growable: false);
    return InspirationFeedPageModel(
      items: items,
      totalCount: (data['totalCount'] as num?)?.toInt() ?? items.length,
      nextCursor: (data['nextCursor'] ?? '').toString(),
      hasMore: data['hasMore'] == true,
    );
  }

  Future<List<InspirationGalleryItemModel>> _loadGalleryFromFirestore() async {
    final sourceDocs =
        await Future.wait<List<QueryDocumentSnapshot<Map<String, dynamic>>>>([
          _fetchActiveDocuments('inspiration_gallery'),
          _fetchActiveDocuments('products'),
        ]);
    final out = _mergeSources(sourceDocs[0], sourceDocs[1]);
    if (out.isNotEmpty) {
      _cachedItems = out;
      _cachedItemsAt = DateTime.now();
    }
    return out;
  }

  List<InspirationGalleryItemModel> _mergeSources(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> galleryDocs,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> productDocs,
  ) {
    final galleryItems = galleryDocs
        .map(
          (doc) => mapInspirationGalleryDocument(
            doc.data(),
            documentId: doc.id,
            isProductDocument: false,
          ),
        )
        .whereType<InspirationGalleryItemModel>()
        .toList(growable: false);

    final seenProductIds = galleryItems
        .map((item) => item.productId.trim())
        .where((id) => id.isNotEmpty)
        .toSet();

    final productItems = productDocs
        .map(
          (doc) => mapInspirationGalleryDocument(
            doc.data(),
            documentId: doc.id,
            isProductDocument: true,
          ),
        )
        .whereType<InspirationGalleryItemModel>()
        .where((item) => !seenProductIds.contains(item.productId))
        .toList(growable: false);

    return <InspirationGalleryItemModel>[...galleryItems, ...productItems];
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
  _fetchInitialDocuments(String collectionName) async {
    final collection = _firestore.collection(collectionName);
    try {
      final snapshot = await collection
          .where('status', isEqualTo: 'active')
          .limit(_initialReadLimit)
          .get()
          .timeout(_fetchTimeout);
      if (snapshot.docs.isNotEmpty) {
        final docs = snapshot.docs.toList()..sort(_compareNewestFirst);
        return docs;
      }
    } catch (_) {
      // Legacy rows can omit or vary the status field. The bounded broad read
      // below applies the same normalized status rule as the complete fetch.
    }

    final snapshot = await collection
        .limit(_initialReadLimit)
        .get()
        .timeout(_fetchTimeout);
    return snapshot.docs
        .where((doc) => _isActiveForGallery(doc.data()))
        .toList(growable: false)
      ..sort(_compareNewestFirst);
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
  _fetchActiveDocuments(String collectionName) async {
    final collection = _firestore.collection(collectionName);
    try {
      final docs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
      DocumentSnapshot<Map<String, dynamic>>? lastDocument;
      while (true) {
        var pageQuery = collection
            .orderBy(FieldPath.documentId)
            .limit(_pageSize);
        if (lastDocument != null) {
          pageQuery = pageQuery.startAfterDocument(lastDocument);
        }
        final snapshot = await pageQuery.get().timeout(_fetchTimeout);
        if (snapshot.docs.isEmpty) break;
        docs.addAll(snapshot.docs);
        lastDocument = snapshot.docs.last;
        if (snapshot.docs.length < _pageSize) break;
      }
      docs.removeWhere((doc) => !_isActiveForGallery(doc.data()));
      docs.sort(_compareNewestFirst);
      return List<QueryDocumentSnapshot<Map<String, dynamic>>>.unmodifiable(
        docs,
      );
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied' ||
          error.code == 'unauthenticated') {
        rethrow;
      }
      rethrow;
    }
  }
}

bool _isActiveForGallery(Map<String, dynamic> data) {
  final status = (data['status'] ?? '').toString().toLowerCase().trim();
  return status.isEmpty || status == 'active';
}

int _compareNewestFirst(
  QueryDocumentSnapshot<Map<String, dynamic>> a,
  QueryDocumentSnapshot<Map<String, dynamic>> b,
) {
  final at = a.data()['updatedAt'];
  final bt = b.data()['updatedAt'];
  if (at is Timestamp && bt is Timestamp) return bt.compareTo(at);
  if (at is Timestamp) return -1;
  if (bt is Timestamp) return 1;
  return 0;
}
