import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MarketplaceBidService {
  MarketplaceBidService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  Future<String> postBidProject({
    required String scope,
    required String projectTitle,
    required String designId,
    required int estimatedAmountByApp,
    required Map<String, dynamic> estimatePayload,
  }) async {
    final user = _auth.currentUser;
    final uid = user?.uid ?? '';

    String homeownerName = '';
    String homeownerPhone = '';
    if (uid.isNotEmpty) {
      try {
        final snap = await _db.collection('fabricators').doc(uid).get();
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
      'expiresAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 7))),
      'source': 'fabricator_app',
    });
    return ref.id;
  }
}
