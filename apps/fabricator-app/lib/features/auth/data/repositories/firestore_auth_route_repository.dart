import 'package:app/core/router/app_router.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/repositories/auth_route_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreAuthRouteRepository implements AuthRouteRepository {
  FirestoreAuthRouteRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Future<String> routeForCurrentUser({String? uid}) async {
    final accessState = await accessStateForCurrentUser(uid: uid);
    return switch (accessState) {
      FabricatorAuthAccessState.guest => AppRouter.fabricatorVerification,
      FabricatorAuthAccessState.pendingOtp =>
        AppRouter.loginSignupFiveOtpVerification,
      FabricatorAuthAccessState.verificationRequired =>
        AppRouter.fabricatorInterface,
      FabricatorAuthAccessState.approvalPending ||
      FabricatorAuthAccessState.approvalRejected ||
      FabricatorAuthAccessState.approved => AppRouter.fabricatorInterface,
    };
  }

  @override
  Future<FabricatorAuthAccessState> accessStateForCurrentUser({
    String? uid,
  }) async {
    final resolvedUid = uid ?? _auth.currentUser?.uid;
    if (resolvedUid == null || resolvedUid.isEmpty) {
      return FabricatorAuthAccessState.guest;
    }

    final snapshot = await _firestore
        .collection('users')
        .doc(resolvedUid)
        .get();
    return _accessStateForUserData(snapshot.data());
  }

  FabricatorAuthAccessState _accessStateForUserData(
    Map<String, dynamic>? userData,
  ) {
    final role = (userData?['role'] ?? '').toString().trim().toLowerCase();
    final accountStatus = (userData?['accountStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final verificationStatus = (userData?['verificationStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    final roleAllowed =
        role == 'fabricator' ||
        role == 'admin' ||
        role == 'super_admin' ||
        role == 'support';
    if (!roleAllowed) {
      return FabricatorAuthAccessState.guest;
    }

    final approved =
        accountStatus == 'active' ||
        accountStatus == 'approved' ||
        verificationStatus == 'approved';
    if (approved) {
      return FabricatorAuthAccessState.approved;
    }

    final rejected =
        accountStatus.contains('reject') ||
        accountStatus.contains('declin') ||
        verificationStatus.contains('reject') ||
        verificationStatus.contains('declin');
    if (rejected) {
      return FabricatorAuthAccessState.approvalRejected;
    }

    final pending =
        accountStatus == 'verification_pending' ||
        accountStatus == 'pending' ||
        verificationStatus == 'pending';
    if (pending) {
      return FabricatorAuthAccessState.approvalPending;
    }

    return FabricatorAuthAccessState.verificationRequired;
  }
}
