import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
      return;
    }

    final payload = <String, dynamic>{
      'userId': user.uid,
      'title': draft.title,
      'type': draft.flowLabel,
      'lengthText': draft.lengthText,
      'heightText': draft.heightText,
      'pillarOption': draft.pillarOption,
      'total': total,
      'createdAt': FieldValue.serverTimestamp(),
    }..removeWhere((key, value) => value == null);
    final folderIconId = draft.folderIconId;
    if (folderIconId != null && folderIconId.isNotEmpty) {
      EstimateFolderIcons.putFolderIconId(payload, folderIconId);
    }

    await _firestore.collection('saved_estimates').add(payload);
    await _firestore.collection('notifications').add({
      'userId': user.uid,
      'targetUserId': user.uid,
      'title': 'Estimate Saved',
      'body': 'Your estimate "${draft.title}" has been saved to My Estimates.',
      'createdAt': FieldValue.serverTimestamp(),
      'read': false,
      'type': 'estimate_saved',
    });
  }

  Future<void> publishSavedProject(SavedProject project) async {
    final user = _auth.currentUser;
    if (user == null) {
      return;
    }

    await _firestore.collection('notifications').add({
      'userId': user.uid,
      'targetUserId': user.uid,
      'title': 'Project Posted',
      'body':
          'Your project "${project.title}" has been posted to the Marketplace.',
      'createdAt': FieldValue.serverTimestamp(),
      'read': false,
      'type': 'project_posted',
    });
  }
}
