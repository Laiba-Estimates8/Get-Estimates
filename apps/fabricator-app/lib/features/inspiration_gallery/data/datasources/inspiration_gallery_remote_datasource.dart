import 'dart:async';

import 'package:app/features/inspiration_gallery/data/models/inspiration_gallery_item_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class InspirationGalleryRemoteDataSource {
  InspirationGalleryRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const Duration sessionCacheTtl = Duration(minutes: 10);
  static const Duration _fetchTimeout = Duration(seconds: 30);
  static const int _fallbackBroadReadLimit = 2000;

  List<InspirationGalleryItemModel>? _cachedItems;
  DateTime? _cachedItemsAt;

  Future<List<InspirationGalleryItemModel>> loadGallery({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh &&
        _cachedItems != null &&
        _cachedItemsAt != null &&
        DateTime.now().difference(_cachedItemsAt!) < sessionCacheTtl) {
      return _cachedItems!;
    }

    final galleryDocs = await _fetchActiveDocuments('inspiration_gallery');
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

    final productDocs = await _fetchActiveDocuments('products');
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
      final snapshot = await collection
          .where('status', isEqualTo: 'active')
          .get()
          .timeout(_fetchTimeout);
      var docs = snapshot.docs.toList(growable: false);
      if (docs.isEmpty) {
        final broad = await collection
            .limit(_fallbackBroadReadLimit)
            .get()
            .timeout(_fetchTimeout);
        docs = broad.docs
            .where((doc) => isActiveForGallery(doc.data()))
            .toList(growable: false);
      }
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
