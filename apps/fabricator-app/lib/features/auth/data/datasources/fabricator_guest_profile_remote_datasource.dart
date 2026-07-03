import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FabricatorGuestProfileRemoteDataSource {
  FabricatorGuestProfileRemoteDataSource({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<void> completeGuestProfile({
    required String fullName,
    required String city,
    required String phoneNumber,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Your session expired. Please verify your phone again.',
      );
    }

    final ref = _firestore.collection('users').doc(user.uid);
    final snapshot = await ref.get();
    final existing = snapshot.data() ?? const <String, dynamic>{};
    final accountStatus = (existing['accountStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final verificationStatus = (existing['verificationStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final isApproved =
        accountStatus == 'active' ||
        accountStatus == 'approved' ||
        verificationStatus == 'approved';
    final isPending =
        accountStatus == 'verification_pending' ||
        accountStatus == 'pending' ||
        verificationStatus == 'pending';

    final payload = <String, dynamic>{
      'uid': user.uid,
      'role': 'fabricator',
      'fullName': fullName,
      'name': fullName,
      'city': city,
      'phoneNumber': phoneNumber,
      'phone': phoneNumber,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (!isApproved && !isPending) {
      payload['accountStatus'] = 'verification_required';
      payload['verificationStatus'] = 'not_submitted';
    }
    if (!snapshot.exists) {
      payload['createdAt'] = FieldValue.serverTimestamp();
    }

    await ref.set(payload, SetOptions(merge: true));

    try {
      await user.updateDisplayName(fullName);
    } catch (_) {}
  }
}
