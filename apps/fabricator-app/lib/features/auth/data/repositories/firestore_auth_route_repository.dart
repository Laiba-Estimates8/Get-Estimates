import 'package:app/core/fabricator/fabricator_account_state.dart';
import 'package:app/core/logging/fabricator_logger.dart';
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

    final traceId = FabricatorLogger.traceId('auth-route');
    final stopwatch = Stopwatch()..start();
    const documentPath = 'users/{uid}';
    FabricatorLogger.info('firestore_query_start', {
      'feature': 'auth',
      'route': 'auth_gate',
      'collection': 'users',
      'documentPath': documentPath,
      'uid': resolvedUid,
      'traceId': traceId,
    });
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(resolvedUid)
          .get();
      final accessState = _accessStateForUserData(snapshot.data());
      FabricatorLogger.info(
        snapshot.exists ? 'firestore_query_success' : 'firestore_query_empty',
        {
          'feature': 'auth',
          'route': 'auth_gate',
          'collection': 'users',
          'documentPath': documentPath,
          'uid': resolvedUid,
          'durationMs': stopwatch.elapsedMilliseconds,
          'traceId': traceId,
          'accessState': accessState.name,
        },
      );
      return accessState;
    } catch (error) {
      FabricatorLogger.error('firestore_query_error', {
        'feature': 'auth',
        'route': 'auth_gate',
        'collection': 'users',
        'documentPath': documentPath,
        'uid': resolvedUid,
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
        'errorType': error.runtimeType,
      });
      rethrow;
    }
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
