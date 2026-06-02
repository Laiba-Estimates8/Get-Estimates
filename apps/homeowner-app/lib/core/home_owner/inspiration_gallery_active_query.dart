import 'dart:async' show TimeoutException;
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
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

List<QueryDocumentSnapshot<Map<String, dynamic>>> _atMost200(
  List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
) {
  if (docs.length > 200) {
    return docs.sublist(0, 200);
  }
  return docs;
}

/// True when this row should appear in the homeowner gallery (lowercase [status]).
bool _isActiveForGallery(Map<String, dynamic> data) {
  final s = (data['status'] ?? '').toString().toLowerCase().trim();
  return s.isEmpty || s == 'active';
}

/// Shared loader for "active" [inspiration_gallery] rows used by the gallery page
/// and the home carousel.
///
/// We intentionally **do not** use `orderBy('updatedAt')` on the server: in Firestore,
/// a compound `where` + `orderBy` on another field can **exclude documents that are
/// missing [updatedAt]**, which makes the UI look "empty" even when rows exist.
/// Sorting is done in memory after a plain equality query on [status] (or a capped read).
/// Per Firebase rules, [permission-denied] / [unauthenticated] rethrows — no second call.
///
/// **Field projection:** Flutter `Query` does not support `.select()` / field masks
/// (offline cache consistency). Payload reduction would require a slim mirror
/// collection or server-side API. See audit FIX 3.
const Duration _galleryDocsCacheTtl = Duration(minutes: 10);
const Duration _firestoreGalleryFetchTimeout = Duration(seconds: 30);

List<QueryDocumentSnapshot<Map<String, dynamic>>>? _cachedGalleryDocs;
DateTime? _cachedGalleryDocsAt;
Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>? _galleryDocsInFlight;

void invalidateActiveInspirationGalleryDocumentCache() {
  _cachedGalleryDocs = null;
  _cachedGalleryDocsAt = null;
  _galleryDocsInFlight = null;
}

Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
    fetchActiveInspirationGalleryDocuments({
  bool forceRefresh = false,
}) async {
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
  }).catchError((Object e) {
    _galleryDocsInFlight = null;
    throw e;
  });

  return _galleryDocsInFlight!;
}

Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
    _fetchActiveInspirationGalleryDocuments() async {
  final col = FirebaseFirestore.instance.collection('inspiration_gallery');
  try {
    // Single-field `status` equality — includes every active doc, even if [updatedAt] is null.
    final snapshot = await col
        .where('status', isEqualTo: 'active')
        .get()
        .timeout(
          _firestoreGalleryFetchTimeout,
          onTimeout: () => throw TimeoutException(
            'Firestore gallery fetch timed out',
          ),
        );
    var docs = snapshot.docs.toList();
    if (kDebugMode) {
      debugPrint('inspiration_gallery: status==active count=${docs.length}');
    }

    if (docs.isEmpty) {
      // Legacy rows: missing or differently-cased [status] (e.g. only older admin imports).
      final broad = await col
          .limit(400)
          .get()
          .timeout(
            _firestoreGalleryFetchTimeout,
            onTimeout: () => throw TimeoutException(
              'Firestore gallery legacy fetch timed out',
            ),
          );
      docs = broad.docs
          .where(
            (d) => _isActiveForGallery(d.data()),
          )
          .toList();
      if (kDebugMode) {
        debugPrint('inspiration_gallery: legacy cap scan (active/empty status) count=${docs.length}');
      }
    }

    docs.sort(_cmpUpdatedAtNewestFirst);
    return _atMost200(docs);
  } catch (e, st) {
    if (e is FirebaseException) {
      if (e.code == 'permission-denied' || e.code == 'unauthenticated') {
        rethrow;
      }
    }
    debugPrint(
      'inspiration_gallery: primary load failed; trying capped read. $e\n$st',
    );
    final broad = await col
        .limit(400)
        .get()
        .timeout(
          _firestoreGalleryFetchTimeout,
          onTimeout: () => throw TimeoutException(
            'Firestore gallery fallback fetch timed out',
          ),
        );
    var docs = broad.docs
        .where((d) => _isActiveForGallery(d.data()))
        .toList();
    docs.sort(_cmpUpdatedAtNewestFirst);
    if (kDebugMode) {
      debugPrint('inspiration_gallery: capped read count=${docs.length}');
    }
    return _atMost200(docs);
  }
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
    buckets.putIfAbsent(key.isEmpty ? 'uncategorized' : key, () => []).add(item);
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
