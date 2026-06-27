import 'dart:async' show TimeoutException;
import 'dart:math';

import 'package:app/core/services/app_error_monitoring.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:flutter/foundation.dart';

int _cmpUpdatedAtNewestFirst(
  QueryDocumentSnapshot<Map<String, dynamic>> a,
  QueryDocumentSnapshot<Map<String, dynamic>> b,
) {
  final at = a.data()['updatedAt'];
  final bt = b.data()['updatedAt'];
  if (at is Timestamp && bt is Timestamp) {
    return bt.compareTo(at);
  }
  if (at is Timestamp) return -1;
  if (bt is Timestamp) return 1;
  return 0;
}

/// True when this row should appear in the homeowner gallery (lowercase [status]).
bool _isActiveForGallery(Map<String, dynamic> data) {
  final s = (data['status'] ?? '').toString().toLowerCase().trim();
  return s.isEmpty || s == 'active';
}

const Duration _galleryDocsCacheTtl = Duration(minutes: 10);
const Duration _firestoreGalleryFetchTimeout = Duration(seconds: 30);
const int _fallbackBroadReadLimit = 2000;

List<QueryDocumentSnapshot<Map<String, dynamic>>>? _cachedGalleryDocs;
DateTime? _cachedGalleryDocsAt;
Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>? _galleryDocsInFlight;
List<QueryDocumentSnapshot<Map<String, dynamic>>>? _cachedProductDocs;
DateTime? _cachedProductDocsAt;
Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>? _productDocsInFlight;

void invalidateActiveInspirationGalleryDocumentCache() {
  _cachedGalleryDocs = null;
  _cachedGalleryDocsAt = null;
  _galleryDocsInFlight = null;
  _cachedProductDocs = null;
  _cachedProductDocsAt = null;
  _productDocsInFlight = null;
}

Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
fetchActiveInspirationGalleryDocuments({bool forceRefresh = false}) async {
  if (!forceRefresh &&
      _cachedGalleryDocs != null &&
      _cachedGalleryDocsAt != null &&
      DateTime.now().difference(_cachedGalleryDocsAt!) < _galleryDocsCacheTtl) {
    return _cachedGalleryDocs!;
  }

  if (_galleryDocsInFlight != null) {
    return _galleryDocsInFlight!;
  }

  _galleryDocsInFlight = _fetchActiveInspirationGalleryDocuments()
      .then((docs) {
        _cachedGalleryDocs = docs;
        _cachedGalleryDocsAt = DateTime.now();
        _galleryDocsInFlight = null;
        return docs;
      })
      .catchError((Object e) {
        _galleryDocsInFlight = null;
        throw e;
      });

  return _galleryDocsInFlight!;
}

Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
_fetchActiveInspirationGalleryDocuments() async {
  final col = FirebaseFirestore.instance.collection('inspiration_gallery');
  try {
    final snapshot = await col
        .where('status', isEqualTo: 'active')
        .get()
        .timeout(
          _firestoreGalleryFetchTimeout,
          onTimeout: () =>
              throw TimeoutException('Firestore gallery fetch timed out'),
        );
    var docs = snapshot.docs.toList();
    if (kDebugMode) {
      appDebugLog('inspiration_gallery: status==active count=${docs.length}');
    }

    if (docs.isEmpty) {
      final broad = await col
          .limit(_fallbackBroadReadLimit)
          .get()
          .timeout(
            _firestoreGalleryFetchTimeout,
            onTimeout: () => throw TimeoutException(
              'Firestore gallery legacy fetch timed out',
            ),
          );
      docs = broad.docs.where((d) => _isActiveForGallery(d.data())).toList();
      if (kDebugMode) {
        appDebugLog(
          'inspiration_gallery: legacy cap scan (active/empty status) count=${docs.length}',
        );
      }
    }

    docs.sort(_cmpUpdatedAtNewestFirst);
    return docs;
  } catch (e, st) {
    if (e is FirebaseException) {
      if (e.code == 'permission-denied' || e.code == 'unauthenticated') {
        rethrow;
      }
    }
    await reportAppError(
      screenName: 'InspirationGalleryDataSource',
      operation: 'fetchActiveInspirationGalleryDocuments',
      errorCategory: 'FirestoreGalleryReadError',
      message: 'Inspiration gallery Firestore read failed',
      error: e,
      stackTrace: st,
      severity: ErrorSeverity.medium,
    );
    appDebugLog(
      'inspiration_gallery: primary load failed; trying capped read. $e\n$st',
    );
    final broad = await col
        .limit(_fallbackBroadReadLimit)
        .get()
        .timeout(
          _firestoreGalleryFetchTimeout,
          onTimeout: () => throw TimeoutException(
            'Firestore gallery fallback fetch timed out',
          ),
        );
    final docs = broad.docs.where((d) => _isActiveForGallery(d.data())).toList()
      ..sort(_cmpUpdatedAtNewestFirst);
    if (kDebugMode) {
      appDebugLog('inspiration_gallery: capped read count=${docs.length}');
    }
    return docs;
  }
}

Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
fetchActiveInspirationProductDocuments({bool forceRefresh = false}) async {
  if (!forceRefresh &&
      _cachedProductDocs != null &&
      _cachedProductDocsAt != null &&
      DateTime.now().difference(_cachedProductDocsAt!) < _galleryDocsCacheTtl) {
    return _cachedProductDocs!;
  }

  if (_productDocsInFlight != null) {
    return _productDocsInFlight!;
  }

  _productDocsInFlight = _fetchActiveInspirationProductDocuments()
      .then((docs) {
        _cachedProductDocs = docs;
        _cachedProductDocsAt = DateTime.now();
        _productDocsInFlight = null;
        return docs;
      })
      .catchError((Object e) {
        _productDocsInFlight = null;
        throw e;
      });

  return _productDocsInFlight!;
}

Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
_fetchActiveInspirationProductDocuments() async {
  final col = FirebaseFirestore.instance.collection('products');
  try {
    final snapshot = await col
        .where('status', isEqualTo: 'active')
        .get()
        .timeout(
          _firestoreGalleryFetchTimeout,
          onTimeout: () =>
              throw TimeoutException('Firestore products fetch timed out'),
        );
    var docs = snapshot.docs.toList();
    if (kDebugMode) {
      appDebugLog('products: status==active count=${docs.length}');
    }

    if (docs.isEmpty) {
      final broad = await col
          .limit(_fallbackBroadReadLimit)
          .get()
          .timeout(
            _firestoreGalleryFetchTimeout,
            onTimeout: () => throw TimeoutException(
              'Firestore products legacy fetch timed out',
            ),
          );
      docs = broad.docs.where((d) => _isActiveForGallery(d.data())).toList();
      if (kDebugMode) {
        appDebugLog(
          'products: legacy cap scan (active/empty status) count=${docs.length}',
        );
      }
    }

    docs.sort(_cmpUpdatedAtNewestFirst);
    return docs;
  } catch (e, st) {
    if (e is FirebaseException) {
      if (e.code == 'permission-denied' || e.code == 'unauthenticated') {
        rethrow;
      }
    }
    await reportAppError(
      screenName: 'InspirationGalleryDataSource',
      operation: 'fetchActiveInspirationProductDocuments',
      errorCategory: 'FirestoreProductReadError',
      message: 'Inspiration product Firestore read failed',
      error: e,
      stackTrace: st,
      severity: ErrorSeverity.medium,
    );
    appDebugLog('products: primary load failed; trying capped read. $e\n$st');
    final broad = await col
        .limit(_fallbackBroadReadLimit)
        .get()
        .timeout(
          _firestoreGalleryFetchTimeout,
          onTimeout: () => throw TimeoutException(
            'Firestore products fallback fetch timed out',
          ),
        );
    final docs = broad.docs.where((d) => _isActiveForGallery(d.data())).toList()
      ..sort(_cmpUpdatedAtNewestFirst);
    return docs;
  }
}

typedef ActiveInspirationFirestoreSources = ({
  List<QueryDocumentSnapshot<Map<String, dynamic>>> galleryDocs,
  List<QueryDocumentSnapshot<Map<String, dynamic>>> productDocs,
});

Future<ActiveInspirationFirestoreSources> fetchActiveInspirationSources({
  bool forceRefresh = false,
}) async {
  if (forceRefresh) {
    invalidateActiveInspirationGalleryDocumentCache();
  }

  final galleryDocs = await fetchActiveInspirationGalleryDocuments(
    forceRefresh: forceRefresh,
  );
  final productDocs = await fetchActiveInspirationProductDocuments(
    forceRefresh: forceRefresh,
  );
  return (galleryDocs: galleryDocs, productDocs: productDocs);
}

/// Mixes gallery rows so the feed interleaves different categories instead of
/// clustering by upload time.
List<T> interleaveInspirationGalleryByCategory<T>(
  Iterable<T> items,
  String Function(T item) categoryKey,
) {
  final source = items.toList(growable: false);
  if (source.length <= 1) return source;

  final rng = Random();
  final buckets = <String, List<T>>{};
  for (final item in source) {
    final key = categoryKey(item).trim().toLowerCase();
    buckets
        .putIfAbsent(key.isEmpty ? 'uncategorized' : key, () => [])
        .add(item);
  }

  if (buckets.length <= 1) {
    return List<T>.from(source)..shuffle(rng);
  }

  for (final bucket in buckets.values) {
    bucket.shuffle(rng);
  }

  final keys = buckets.keys.toList()..shuffle(rng);
  final mixed = <T>[];
  while (buckets.values.any((list) => list.isNotEmpty)) {
    for (final key in keys) {
      final bucket = buckets[key]!;
      if (bucket.isNotEmpty) {
        mixed.add(bucket.removeAt(0));
      }
    }
  }
  return mixed;
}
