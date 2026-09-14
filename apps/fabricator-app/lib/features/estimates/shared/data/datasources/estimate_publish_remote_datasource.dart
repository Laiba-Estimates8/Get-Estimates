import 'dart:convert';

import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';

class EstimatePublishRemoteDataSource {
  EstimatePublishRemoteDataSource(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<void> saveEstimate(
    EstimateDraft draft, {
    required double total,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in before saving an estimate.');
    }
    if (!total.isFinite || total < 0) {
      throw ArgumentError.value(total, 'total', 'Invalid estimate total');
    }

    final payload = <String, dynamic>{
      'userId': user.uid,
      'designId': draft.designId,
      'title': draft.title,
      'type': draft.flowLabel,
      'lengthText': draft.lengthText,
      'heightText': draft.heightText,
      'pillarOption': draft.pillarOption,
      'total': total,
      'quantity': draft.quantity,
      'productId': draft.productId,
      'materialPricePerSqft': draft.materialPricePerSqft,
      'previewImageAsset': draft.previewImageAsset,
      'windowEstimates': draft.windowEstimates,
    }..removeWhere((key, value) => value == null);
    final folderIconId = draft.folderIconId;
    if (folderIconId != null && folderIconId.isNotEmpty) {
      EstimateFolderIcons.putFolderIconId(payload, folderIconId);
    }

    final fingerprint = sha256.convert(utf8.encode(jsonEncode(payload)));
    final estimateId = '${user.uid}_fabricator_$fingerprint';
    final estimateRef = _firestore
        .collection('saved_estimates')
        .doc(estimateId);
    final notificationRef = _firestore
        .collection('notifications')
        .doc('estimate_saved_$estimateId');
    await _firestore.runTransaction<void>((transaction) async {
      final existing = await transaction.get(estimateRef);
      if (existing.exists) return;
      transaction.set(estimateRef, {
        ...payload,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(notificationRef, {
        'userId': user.uid,
        'targetUserId': user.uid,
        'title': 'Estimate Saved',
        'body':
            'Your estimate "${draft.title}" has been saved to My Estimates.',
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
        'type': 'estimate_saved',
        'estimateId': estimateId,
      });
    });
  }

  Future<void> publishSavedProject(SavedProject project) async {
    // Marketplace creation is currently restricted to homeowners by root rules.
    throw StateError(
      'Your estimate is saved. Marketplace posting is not available for this role.',
    );
  }
}
