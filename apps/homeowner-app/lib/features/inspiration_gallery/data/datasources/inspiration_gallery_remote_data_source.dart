import 'dart:async' show TimeoutException;
import 'dart:math';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';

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
const Duration _firestoreGalleryFetchTimeout = Duration(seconds: 15);
const int _fallbackBroadReadLimit = 80;
const int _completeGalleryReadPageSize = 80;
const int _completeGalleryReadLimit = 480;
const int _initialGalleryReadLimit = 80;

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
  final startedAt = DateTime.now();
  HomeownerLogger.repositoryLoadStart(
    feature: 'gallery',
    route: 'homeowner_inspiration_gallery',
    operation: 'fetchActiveInspirationGalleryDocuments',
    fields: <String, Object?>{
      'collection': 'inspiration_gallery',
      'queryShape':
          'status==active paginated(pageSize:$_completeGalleryReadPageSize)',
    },
  );
  try {
    final activeQuery = col.where('status', isEqualTo: 'active');
    var docs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    DocumentSnapshot<Map<String, dynamic>>? lastDocument;
    while (docs.length < _completeGalleryReadLimit) {
      final remaining = _completeGalleryReadLimit - docs.length;
      var pageQuery = activeQuery.limit(
        min(_completeGalleryReadPageSize, remaining),
      );
      if (lastDocument != null) {
        pageQuery = pageQuery.startAfterDocument(lastDocument);
      }
      final snapshot = await pageQuery.get().timeout(
        _firestoreGalleryFetchTimeout,
        onTimeout: () =>
            throw TimeoutException('Firestore gallery fetch timed out'),
      );
      if (snapshot.docs.isEmpty) break;
      docs.addAll(snapshot.docs);
      lastDocument = snapshot.docs.last;
      if (snapshot.docs.length < min(_completeGalleryReadPageSize, remaining)) {
        break;
      }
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
    }

    docs.sort(_cmpUpdatedAtNewestFirst);
    HomeownerLogger.repositoryLoadSuccess(
      feature: 'gallery',
      route: 'homeowner_inspiration_gallery',
      operation: 'fetchActiveInspirationGalleryDocuments',
      durationMs: DateTime.now().difference(startedAt).inMilliseconds,
      fields: <String, Object?>{
        'collection': 'inspiration_gallery',
        'queryShape':
            'status==active paginated(pageSize:$_completeGalleryReadPageSize)',
        'documentCount': docs.length,
      },
    );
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
    HomeownerLogger.repositoryLoadError(
      feature: 'gallery',
      route: 'homeowner_inspiration_gallery',
      operation: 'fetchActiveInspirationGalleryDocuments',
      durationMs: DateTime.now().difference(startedAt).inMilliseconds,
      error: e,
      stackTrace: st,
      fields: <String, Object?>{
        'collection': 'inspiration_gallery',
        'queryShape': 'status==active',
        'fallback': 'broad_read',
      },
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
    HomeownerLogger.repositoryLoadSuccess(
      feature: 'gallery',
      route: 'homeowner_inspiration_gallery',
      operation: 'fetchActiveInspirationGalleryDocumentsFallback',
      durationMs: DateTime.now().difference(startedAt).inMilliseconds,
      fields: <String, Object?>{
        'collection': 'inspiration_gallery',
        'queryShape': 'limit($_fallbackBroadReadLimit)',
        'documentCount': docs.length,
      },
    );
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
  final startedAt = DateTime.now();
  HomeownerLogger.repositoryLoadStart(
    feature: 'gallery',
    route: 'homeowner_inspiration_gallery',
    operation: 'fetchActiveInspirationProductDocuments',
    fields: <String, Object?>{
      'collection': 'products',
      'queryShape':
          'status==active paginated(pageSize:$_completeGalleryReadPageSize)',
    },
  );
  try {
    final activeQuery = col.where('status', isEqualTo: 'active');
    var docs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    DocumentSnapshot<Map<String, dynamic>>? lastDocument;
    while (docs.length < _completeGalleryReadLimit) {
      final remaining = _completeGalleryReadLimit - docs.length;
      var pageQuery = activeQuery.limit(
        min(_completeGalleryReadPageSize, remaining),
      );
      if (lastDocument != null) {
        pageQuery = pageQuery.startAfterDocument(lastDocument);
      }
      final snapshot = await pageQuery.get().timeout(
        _firestoreGalleryFetchTimeout,
        onTimeout: () =>
            throw TimeoutException('Firestore products fetch timed out'),
      );
      if (snapshot.docs.isEmpty) break;
      docs.addAll(snapshot.docs);
      lastDocument = snapshot.docs.last;
      if (snapshot.docs.length < min(_completeGalleryReadPageSize, remaining)) {
        break;
      }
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
    }

    docs.sort(_cmpUpdatedAtNewestFirst);
    HomeownerLogger.repositoryLoadSuccess(
      feature: 'gallery',
      route: 'homeowner_inspiration_gallery',
      operation: 'fetchActiveInspirationProductDocuments',
      durationMs: DateTime.now().difference(startedAt).inMilliseconds,
      fields: <String, Object?>{
        'collection': 'products',
        'queryShape':
            'status==active paginated(pageSize:$_completeGalleryReadPageSize)',
        'documentCount': docs.length,
      },
    );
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
    HomeownerLogger.repositoryLoadError(
      feature: 'gallery',
      route: 'homeowner_inspiration_gallery',
      operation: 'fetchActiveInspirationProductDocuments',
      durationMs: DateTime.now().difference(startedAt).inMilliseconds,
      error: e,
      stackTrace: st,
      fields: <String, Object?>{
        'collection': 'products',
        'queryShape': 'status==active',
        'fallback': 'broad_read',
      },
    );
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
    HomeownerLogger.repositoryLoadSuccess(
      feature: 'gallery',
      route: 'homeowner_inspiration_gallery',
      operation: 'fetchActiveInspirationProductDocumentsFallback',
      durationMs: DateTime.now().difference(startedAt).inMilliseconds,
      fields: <String, Object?>{
        'collection': 'products',
        'queryShape': 'limit($_fallbackBroadReadLimit)',
        'documentCount': docs.length,
      },
    );
    return docs;
  }
}

typedef ActiveInspirationFirestoreSources = ({
  List<QueryDocumentSnapshot<Map<String, dynamic>>> galleryDocs,
  List<QueryDocumentSnapshot<Map<String, dynamic>>> productDocs,
});

/// Fast first-paint read used when the local catalog is empty. The complete
/// catalog is refreshed separately in the background by the repository.
Future<ActiveInspirationFirestoreSources>
fetchInitialInspirationSources() async {
  final results = await Future.wait([
    _fetchInitialCollectionSafely('inspiration_gallery'),
    _fetchInitialCollectionSafely('products'),
  ]);
  return (galleryDocs: results[0], productDocs: results[1]);
}

Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
_fetchInitialCollectionSafely(String collectionName) async {
  try {
    return await _fetchInitialCollection(collectionName);
  } catch (error, stackTrace) {
    HomeownerLogger.repositoryLoadError(
      feature: 'gallery',
      route: 'homeowner_inspiration_gallery',
      operation: 'fetchInitialInspirationCollection',
      durationMs: 0,
      error: error,
      stackTrace: stackTrace,
      fields: <String, Object?>{
        'collection': collectionName,
        'nonBlocking': true,
      },
    );
    return const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
  }
}

Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
_fetchInitialCollection(String collectionName) async {
  final collection = FirebaseFirestore.instance.collection(collectionName);
  try {
    final snapshot = await collection
        .where('status', isEqualTo: 'active')
        .limit(_initialGalleryReadLimit)
        .get()
        .timeout(_firestoreGalleryFetchTimeout);
    final docs = snapshot.docs.toList()..sort(_cmpUpdatedAtNewestFirst);
    if (docs.isNotEmpty) return docs;
  } catch (_) {
    // Legacy rows may not have a status field or a status index. Use the
    // bounded fallback below so the first screen remains available.
  }

  final snapshot = await collection
      .limit(_initialGalleryReadLimit)
      .get()
      .timeout(_firestoreGalleryFetchTimeout);
  return snapshot.docs.where((doc) => _isActiveForGallery(doc.data())).toList()
    ..sort(_cmpUpdatedAtNewestFirst);
}

Future<ActiveInspirationFirestoreSources> fetchActiveInspirationSources({
  bool forceRefresh = false,
  bool includeProducts = true,
}) async {
  if (forceRefresh) {
    invalidateActiveInspirationGalleryDocumentCache();
  }

  if (!includeProducts) {
    final galleryDocs = await fetchActiveInspirationGalleryDocuments(
      forceRefresh: forceRefresh,
    );
    return (
      galleryDocs: galleryDocs,
      productDocs: const <QueryDocumentSnapshot<Map<String, dynamic>>>[],
    );
  }

  final results = await Future.wait([
    fetchActiveInspirationGalleryDocuments(forceRefresh: forceRefresh),
    fetchActiveInspirationProductDocuments(forceRefresh: forceRefresh),
  ]);
  return (galleryDocs: results[0], productDocs: results[1]);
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
