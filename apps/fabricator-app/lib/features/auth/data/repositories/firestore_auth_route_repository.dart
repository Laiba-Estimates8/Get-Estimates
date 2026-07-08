import 'package:app/core/fabricator/fabricator_account_state.dart';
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
    if (!isFabricatorRoleAllowed(userData)) {
      return FabricatorAuthAccessState.guest;
    }

    if (isFabricatorApprovedUser(userData)) {
      return FabricatorAuthAccessState.approved;
    }

    final accountStatus = normalizedFabricatorAccountStatus(userData);
    final verificationStatus = normalizedFabricatorVerificationStatus(userData);
    final rejected =
        accountStatus.contains('reject') ||
        accountStatus.contains('declin') ||
        verificationStatus.contains('reject') ||
        verificationStatus.contains('declin');
    if (rejected) {
      return FabricatorAuthAccessState.approvalRejected;
    }

    if (isFabricatorPendingApprovalUser(userData)) {
      return FabricatorAuthAccessState.approvalPending;
    }

    return FabricatorAuthAccessState.verificationRequired;
  }
}
