import 'dart:math';

import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MarketplaceBidService {
  MarketplaceBidService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<String> postBidProject({
    required String scope,
    required String projectTitle,
    required String designId,
    required int estimatedAmountByApp,
    required Map<String, dynamic> estimatePayload,
  }) async {
    final user = HomeownerAuthSessionUseCase.instance.authenticatedUser;
    final uid = user?.uid ?? '';
    if (uid.isEmpty) {
      throw FirebaseAuthException(
        code: 'login-required',
        message:
            'A verified homeowner account is required before posting a project.',
      );
    }

    String homeownerName = '';
    String homeownerPhone = '';
    if (uid.isNotEmpty) {
      try {
        final snap = await _db.collection('users').doc(uid).get();
        final data = snap.data() ?? const <String, dynamic>{};
        homeownerName = (data['fullName'] ?? data['name'] ?? '').toString();
        homeownerPhone = (data['phoneNumber'] ?? data['phone'] ?? '')
            .toString();
      } catch (_) {
        // best-effort enrichment only
      }
    }

    if (homeownerName.trim().isEmpty && user != null) {
      final dn = user.displayName?.trim();
      if (dn != null && dn.isNotEmpty) homeownerName = dn;
    }
    if (homeownerPhone.trim().isEmpty && user != null) {
      final ph = user.phoneNumber?.trim();
      if (ph != null && ph.isNotEmpty) homeownerPhone = ph;
    }

    final mergedPayload = Map<String, dynamic>.from(estimatePayload);
    mergedPayload['budgetPkr'] = estimatedAmountByApp;

    /// Display-only cap for synthetic “views” on the listing card (42–58).
    final syntheticViewCap = 42 + Random().nextInt(17);

    final ref = await _db.collection('bid_projects').add({
      'homeownerId': uid,
      'homeownerName': homeownerName,
      'homeownerPhone': homeownerPhone,
      'scope': scope,
      'projectTitle': projectTitle,
      'designId': designId,
      'estimatedAmountByApp': estimatedAmountByApp,
      'estimatePayload': mergedPayload,
      'status': 'Live',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(
        DateTime.now().add(const Duration(days: 7)),
      ),
      'source': 'homeowner_app',
      'syntheticViewCap': syntheticViewCap,
    });
    return ref.id;
  }

  /// True when this design already has a marketplace listing that is still open
  /// (before [expiresAt] and not manually closed).
  Future<bool> hasActiveListingForDesign(String designId) async {
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
    if (uid == null || uid.isEmpty || designId.isEmpty) return false;
    try {
      final snap = await _db
          .collection('bid_projects')
          .where('homeownerId', isEqualTo: uid)
          .where('designId', isEqualTo: designId)
          .limit(8)
          .get();
      final now = DateTime.now();
      for (final doc in snap.docs) {
        final d = doc.data();
        if ((d['acceptedResponseId'] ?? '').toString().trim().isNotEmpty) {
          continue;
        }
        final status = (d['status'] ?? 'Live').toString().toLowerCase();
        if (status == 'closed' || status == 'cancelled') continue;
        final exp = d['expiresAt'];
        if (exp is Timestamp && exp.toDate().isAfter(now)) {
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
