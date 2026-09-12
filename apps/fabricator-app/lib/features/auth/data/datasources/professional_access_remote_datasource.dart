import 'package:app/features/auth/data/models/professional_access_model.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfessionalAccessRemoteDataSource {
  ProfessionalAccessRemoteDataSource({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  String? get currentUserId => _auth.currentUser?.uid;

  Future<ProfessionalAccessModel> load(ProfessionalRole requestedRole) async {
    final user = _auth.currentUser;
    if (user == null) {
      return const ProfessionalAccessModel(
        uid: '',
        isAuthenticated: false,
        hasDesignerRole: false,
        fullName: '',
        city: '',
        verificationStatus: ProfessionalVerificationStatus.notSubmitted,
        source: ProfessionalAccessSource.guest,
      );
    }

    final verificationCollection = requestedRole == ProfessionalRole.designer
        ? 'architect_verification'
        : 'fabricators_verification';
    final futures = <Future<DocumentSnapshot<Map<String, dynamic>>>>[
      _firestore
          .collection('users')
          .doc(user.uid)
          .get(const GetOptions(source: Source.server)),
      _firestore
          .collection(verificationCollection)
          .doc(user.uid)
          .get(const GetOptions(source: Source.server)),
    ];
    if (requestedRole == ProfessionalRole.fabricator) {
      futures.add(_firestore.collection('fabricators').doc(user.uid).get());
    }
    final snapshots = await Future.wait(futures);
    final userData = snapshots[0].data() ?? const <String, dynamic>{};
    final verificationData = snapshots[1].data() ?? const <String, dynamic>{};
    final roleData = snapshots.length > 2
        ? snapshots[2].data() ?? const <String, dynamic>{}
        : const <String, dynamic>{};
    final workspace = userData['architectWorkspace'] is Map
        ? Map<String, dynamic>.from(userData['architectWorkspace'] as Map)
        : const <String, dynamic>{};
    final availableRoles = <ProfessionalRole>{};
    final primaryRole = ProfessionalRole.fromBackend(userData['role']);
    if (primaryRole != null) availableRoles.add(primaryRole);
    for (final value in userData['roles'] as List? ?? const <Object>[]) {
      final role = ProfessionalRole.fromBackend(value);
      if (role != null) availableRoles.add(role);
    }

    String firstValue(Iterable<Object?> values) {
      for (final value in values) {
        final text = value?.toString().trim() ?? '';
        if (text.isNotEmpty) return text;
      }
      return '';
    }

    return ProfessionalAccessModel(
      uid: user.uid,
      isAuthenticated: true,
      hasDesignerRole: availableRoles.contains(ProfessionalRole.designer),
      fullName: firstValue([
        userData['fullName'],
        userData['name'],
        if (requestedRole == ProfessionalRole.designer)
          workspace['profileName'],
        user.displayName,
      ]),
      city: firstValue([
        userData['city'],
        if (requestedRole == ProfessionalRole.designer)
          workspace['profileLocation'],
        if (requestedRole == ProfessionalRole.fabricator)
          roleData['businessLocation'],
      ]),
      verificationStatus: _statusFor(verificationData, roleData, userData),
      availableRoles: availableRoles,
      primaryRole: primaryRole,
      source: ProfessionalAccessSource.remote,
    );
  }

  Future<void> completeIdentity({
    required ProfessionalRole role,
    required String fullName,
    required String city,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in again to continue.');
    final payload = <String, Object?>{
      'fullName': fullName,
      'name': fullName,
      'city': city,
      'roles': FieldValue.arrayUnion(<String>[role.backendKey]),
      'selectedRole': role.backendKey,
      'selectedRoleAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      if (role == ProfessionalRole.designer)
        'architectWorkspace': <String, Object?>{
          'profileName': fullName,
          'profileLocation': city,
          'profileRole': 'Designer',
          'updatedAt': FieldValue.serverTimestamp(),
        },
    };
    final userReference = _firestore.collection('users').doc(user.uid);
    await userReference.set(payload, SetOptions(merge: true));
    try {
      await user.updateDisplayName(fullName);
    } catch (_) {}
  }

  ProfessionalVerificationStatus _statusFor(
    Map<String, dynamic> verification,
    Map<String, dynamic> roleData,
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
    for (final value in <Object?>[
      verification['status'],
      verification['verificationStatus'],
      verification['accountStatus'],
    ]) {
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
