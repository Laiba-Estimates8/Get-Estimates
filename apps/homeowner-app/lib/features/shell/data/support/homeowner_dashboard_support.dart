import 'dart:async';

import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HomeownerSavedEstimateRecord {
  const HomeownerSavedEstimateRecord({
    required this.firestoreDocId,
    required this.data,
    required this.updatedAtMillis,
  });

  final String firestoreDocId;
  final Map<String, dynamic> data;
  final int? updatedAtMillis;
}

class HomeownerDashboardSupport {
  HomeownerDashboardSupport({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<String?> watchUserDisplayName(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((snap) {
      if (!snap.exists) return null;
      final userData = snap.data();
      if (userData == null) return null;
      final displayName =
          (userData['fullName'] ?? userData['name'] ?? userData['firstName'])
              ?.toString();
      if (displayName == null || displayName.trim().isEmpty) return null;
      return displayName.trim();
    });
  }

  Stream<bool> watchHasUnreadNotifications(String userId) {
    return _firestore
        .collection('notifications')
        .where('targetUserId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .limit(1)
        .snapshots()
        .map((snap) => snap.docs.isNotEmpty);
  }

  Stream<List<HomeownerSavedEstimateRecord>> watchSavedEstimates(
    String userId,
  ) {
    return _firestore
        .collection('saved_estimates')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map(_mapAndSortSavedEstimates);
  }

  Future<List<HomeownerSavedEstimateRecord>> fetchSavedEstimates(
    String userId,
  ) async {
    final snap = await _firestore
        .collection('saved_estimates')
        .where('userId', isEqualTo: userId)
        .get();
    return _mapAndSortSavedEstimates(snap);
  }

  String? get authenticatedUserId =>
      HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;

  List<HomeownerSavedEstimateRecord> _mapAndSortSavedEstimates(
    QuerySnapshot<Map<String, dynamic>> snap,
  ) {
    final records = [
      for (final doc in snap.docs)
        HomeownerSavedEstimateRecord(
          firestoreDocId: doc.id,
          data: Map<String, dynamic>.from(doc.data()),
          updatedAtMillis:
              (doc.data()['updatedAt'] as Timestamp?)?.millisecondsSinceEpoch,
        ),
    ];
    records.sort((a, b) {
      final at = a.updatedAtMillis;
      final bt = b.updatedAtMillis;
      if (at == null && bt == null) return 0;
      if (at == null) return 1;
      if (bt == null) return -1;
      return bt.compareTo(at);
    });
    return records;
  }
}
