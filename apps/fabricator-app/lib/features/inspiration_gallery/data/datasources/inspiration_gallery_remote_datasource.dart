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
  static const int _fallbackBroadReadLimit = 240;
  static const int _pageSize = 500;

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
    final galleryDocs = sourceDocs[0];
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

    final productDocs = sourceDocs[1];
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

    final out = <InspirationGalleryItemModel>[...galleryItems, ...productItems];
    _cachedItems = out;
    _cachedItemsAt = DateTime.now();
    return out;
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
  _fetchActiveDocuments(String collectionName) async {
    bool isActiveForGallery(Map<String, dynamic> data) {
      final status = (data['status'] ?? '').toString().toLowerCase().trim();
      return status.isEmpty || status == 'active';
    }

    int compareNewestFirst(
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

    final collection = _firestore.collection(collectionName);
    try {
      final activeQuery = collection.where('status', isEqualTo: 'active');
      final docs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
      DocumentSnapshot<Map<String, dynamic>>? lastDocument;
      while (true) {
        var pageQuery = activeQuery.limit(_pageSize);
        if (lastDocument != null) {
          pageQuery = pageQuery.startAfterDocument(lastDocument);
        }
        final snapshot = await pageQuery.get().timeout(_fetchTimeout);
        if (snapshot.docs.isEmpty) break;
        docs.addAll(snapshot.docs);
        lastDocument = snapshot.docs.last;
        if (snapshot.docs.length < _pageSize) break;
      }
      if (docs.isEmpty) {
        final broad = await collection
            .limit(_fallbackBroadReadLimit)
            .get()
            .timeout(_fetchTimeout);
        docs.addAll(broad.docs.where((doc) => isActiveForGallery(doc.data())));
      }
      docs.sort(compareNewestFirst);
      return List<QueryDocumentSnapshot<Map<String, dynamic>>>.unmodifiable(
        docs,
      );
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied' ||
          error.code == 'unauthenticated') {
        rethrow;
      }
      final broad = await collection
          .limit(_fallbackBroadReadLimit)
          .get()
          .timeout(_fetchTimeout);
      final docs = broad.docs
          .where((doc) => isActiveForGallery(doc.data()))
          .toList(growable: false);
      docs.sort(compareNewestFirst);
      return docs;
    } catch (_) {
      final broad = await collection
          .limit(_fallbackBroadReadLimit)
          .get()
          .timeout(_fetchTimeout);
      final docs = broad.docs
          .where((doc) => isActiveForGallery(doc.data()))
          .toList(growable: false);
      docs.sort(compareNewestFirst);
      return docs;
    }
  }
}
