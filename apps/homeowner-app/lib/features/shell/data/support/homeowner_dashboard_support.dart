import 'dart:async';

import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:app/features/estimates/shared/presentation/support/homeowner_estimate_feature_access.dart';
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

class HomeownerDashboardHeaderProfile {
  const HomeownerDashboardHeaderProfile({
    required this.displayName,
    required this.photoUrl,
  });

  final String displayName;
  final String photoUrl;
}

class HomeownerDashboardSupport {
  HomeownerDashboardSupport({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<HomeownerDashboardHeaderProfile?> watchUserHeaderProfile(
    String userId,
  ) {
    return _firestore.collection('users').doc(userId).snapshots().map((snap) {
      if (!snap.exists) return null;
      final userData = snap.data();
      if (userData == null) return null;
      final displayName =
          (userData['fullName'] ?? userData['name'] ?? userData['firstName'])
              ?.toString();
      final photoUrl =
          (userData['photoUrl'] ??
                  userData['profileImageUrl'] ??
                  userData['photoURL'])
              ?.toString()
              .trim() ??
          '';
      if (displayName == null || displayName.trim().isEmpty) {
        if (photoUrl.isEmpty) {
          return null;
        }
        return HomeownerDashboardHeaderProfile(
          displayName: 'User',
          photoUrl: photoUrl,
        );
      }
      return HomeownerDashboardHeaderProfile(
        displayName: displayName.trim(),
        photoUrl: photoUrl,
      );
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
    return HomeownerEstimateFeatureAccess.watchSavedEstimatesForUser(
      userId,
    ).map(_mapLocalSavedEstimates);
  }

  Future<List<HomeownerSavedEstimateRecord>> fetchSavedEstimates(
    String userId,
  ) async {
    await HomeownerEstimateFeatureAccess.refreshSavedEstimatesForUser(userId);
    final rows =
        await HomeownerEstimateFeatureAccess.watchSavedEstimatesForUser(
          userId,
        ).first;
    return _mapLocalSavedEstimates(rows);
  }

  String? get authenticatedUserId =>
      HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;

  List<HomeownerSavedEstimateRecord> _mapLocalSavedEstimates(
    List<SavedEstimate> estimates,
  ) {
    return estimates
        .map(
          (estimate) => HomeownerSavedEstimateRecord(
            firestoreDocId:
                estimate.remoteId ??
                '${authenticatedUserId}_${estimate.designId}',
            data: Map<String, dynamic>.from(estimate.detailPayload),
            updatedAtMillis: estimate.updatedAt.millisecondsSinceEpoch,
          ),
        )
        .toList(growable: false);
  }
}
