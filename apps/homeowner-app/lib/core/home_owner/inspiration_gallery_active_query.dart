import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Shared loader for "active" [inspiration_gallery] rows used by the gallery page
/// and the home carousel. Tries the indexed order query first, then falls back to
/// a [status] equality query + in-memory sort so UIs work even if the composite
/// index is still building (or a transient primary-query failure occurred).
/// Per Firebase rules, [permission-denied] / [unauthenticated] rethrows — no second call.
Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
    fetchActiveInspirationGalleryDocuments() async {
  final col = FirebaseFirestore.instance.collection('inspiration_gallery');
  try {
    final snapshot = await col
        .where('status', isEqualTo: 'active')
        .orderBy('updatedAt', descending: true)
        .limit(200)
        .get();
    return snapshot.docs;
  } catch (e, st) {
    if (e is FirebaseException) {
      if (e.code == 'permission-denied' || e.code == 'unauthenticated') {
        rethrow;
      }
    }
    debugPrint(
      'inspiration_gallery: primary query failed; using in-memory sort fallback. $e\n$st',
    );
    final snapshot = await col.where('status', isEqualTo: 'active').get();
    final docs = snapshot.docs.toList()
      ..sort((a, b) {
        final at = a.data()['updatedAt'];
        final bt = b.data()['updatedAt'];
        if (at is Timestamp && bt is Timestamp) {
          return bt.compareTo(at);
        }
        if (at is Timestamp) return -1;
        if (bt is Timestamp) return 1;
        return 0;
      });
    if (docs.length > 200) {
      return docs.sublist(0, 200);
    }
    return docs;
  }
}
