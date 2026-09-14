import 'package:app/features/auth/data/models/professional_access_model.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DesignerAccessRemoteDataSource {
  DesignerAccessRemoteDataSource({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  String? get currentUserId => _auth.currentUser?.uid;

  Future<ProfessionalAccessModel> load() async {
    final user = _auth.currentUser;
    if (user == null) {
      return const ProfessionalAccessModel(
        uid: '',
        isAuthenticated: false,
        hasDesignerRole: false,
        fullName: '',
        city: '',
        verificationStatus: ProfessionalVerificationStatus.notSubmitted,
      );
    }

    final snapshots = await Future.wait([
      _firestore
          .collection('users')
          .doc(user.uid)
          .get(const GetOptions(source: Source.server)),
      _firestore
          .collection('architect_verification')
          .doc(user.uid)
          .get(const GetOptions(source: Source.server)),
    ]);
    final userData = snapshots[0].data() ?? const <String, dynamic>{};
    final verificationData = snapshots[1].data() ?? const <String, dynamic>{};
    final workspace = userData['architectWorkspace'] is Map
        ? Map<String, dynamic>.from(userData['architectWorkspace'] as Map)
        : const <String, dynamic>{};
    final roles =
        (userData['roles'] as List?)
            ?.map((value) => value.toString().trim().toLowerCase())
            .toSet() ??
        const <String>{};
    final role = userData['role']?.toString().trim().toLowerCase() ?? '';

    String firstValue(Iterable<Object?> values) {
      for (final value in values) {
        final text = value?.toString().trim() ?? '';
        if (text.isNotEmpty) return text;
      }
      return '';
    }

    final availableRoles = roles
        .map(ProfessionalRole.fromBackend)
        .whereType<ProfessionalRole>()
        .toSet();
    final primaryRole = ProfessionalRole.fromBackend(role);
    if (primaryRole != null) availableRoles.add(primaryRole);

    return ProfessionalAccessModel(
      uid: user.uid,
      isAuthenticated: true,
      hasDesignerRole: role == 'architect' || roles.contains('architect'),
      fullName: firstValue([
        userData['fullName'],
        userData['name'],
        workspace['profileName'],
        user.displayName,
      ]),
      city: firstValue([userData['city'], workspace['profileLocation']]),
      verificationStatus: _statusFor(verificationData, userData),
      availableRoles: availableRoles,
      primaryRole: primaryRole,
    );
  }

  Future<void> completeIdentity({
    required String fullName,
    required String city,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in again to continue.');
    final userRef = _firestore.collection('users').doc(user.uid);
    await userRef.set({
      'fullName': fullName,
      'name': fullName,
      'city': city,
      'roles': FieldValue.arrayUnion(const ['architect']),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await userRef.update({
      'architectWorkspace.profileName': fullName,
      'architectWorkspace.profileLocation': city,
      'architectWorkspace.profileRole': 'Designer',
      'architectWorkspace.updatedAt': FieldValue.serverTimestamp(),
    });
    try {
      await user.updateDisplayName(fullName);
    } catch (_) {}
  }

  ProfessionalVerificationStatus _statusFor(
    Map<String, dynamic> verification,
    Map<String, dynamic> user,
  ) {
    if (const {
      'suspended',
      'disabled',
      'deleted',
      'pending_deletion',
      'rejected',
      'verification_rejected',
      'verification_required',
    }.contains(user['accountStatus']?.toString().trim().toLowerCase())) {
      return ProfessionalVerificationStatus.rejected;
    }
    if (verification.isEmpty) {
      return ProfessionalVerificationStatus.notSubmitted;
    }
    final values = [
      verification['status'],
      verification['verificationStatus'],
      verification['accountStatus'],
    ];
    for (final value in values) {
      final normalized = value
          ?.toString()
          .trim()
          .toLowerCase()
          .replaceAll('-', '_')
          .replaceAll(' ', '_');
      switch (normalized) {
        case 'approved':
        case 'active':
        case 'verified':
          return ProfessionalVerificationStatus.approved;
        case 'pending':
        case 'verification_pending':
        case 'pending_approval':
          return ProfessionalVerificationStatus.pending;
        case 'rejected':
        case 'verification_rejected':
        case 'declined':
          return ProfessionalVerificationStatus.rejected;
      }
    }
    return ProfessionalVerificationStatus.notSubmitted;
  }
}
