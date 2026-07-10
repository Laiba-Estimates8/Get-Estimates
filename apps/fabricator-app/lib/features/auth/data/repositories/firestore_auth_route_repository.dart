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
    const documentPath =
        'users/{uid}, fabricators/{uid}, fabricators_verification/{uid}';
    FabricatorLogger.info('firestore_query_start', {
      'feature': 'auth',
      'route': 'auth_gate',
      'collection': 'auth_gate_sources',
      'documentPath': documentPath,
      'uid': resolvedUid,
      'traceId': traceId,
    });
    try {
      final snapshots = await Future.wait([
        _firestore.collection('users').doc(resolvedUid).get(),
        _firestore.collection('fabricators').doc(resolvedUid).get(),
        _firestore
            .collection('fabricators_verification')
            .doc(resolvedUid)
            .get(),
      ]);
      final userData = snapshots[0].data();
      final fabricatorData = snapshots[1].data();
      final verificationData = snapshots[2].data();
      final accessState = _accessStateForRecords(
        userData: userData,
        fabricatorData: fabricatorData,
        verificationData: verificationData,
      );
      await _syncCanonicalUserStatusIfNeeded(
        uid: resolvedUid,
        userData: userData,
        fabricatorData: fabricatorData,
        verificationData: verificationData,
      );
      FabricatorLogger.info(
        snapshots[0].exists
            ? 'firestore_query_success'
            : 'firestore_query_empty',
        {
          'feature': 'auth',
          'route': 'auth_gate',
          'collection': 'auth_gate_sources',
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
        'collection': 'auth_gate_sources',
        'documentPath': documentPath,
        'uid': resolvedUid,
        'durationMs': stopwatch.elapsedMilliseconds,
        'traceId': traceId,
        'errorType': error.runtimeType,
      });
      rethrow;
    }
  }

  FabricatorAuthAccessState _accessStateForRecords({
    Map<String, dynamic>? userData,
    Map<String, dynamic>? fabricatorData,
    Map<String, dynamic>? verificationData,
  }) {
    if (!isFabricatorRoleAllowed(userData)) {
      return FabricatorAuthAccessState.guest;
    }

    if (isFabricatorApprovedUserRecords(
      userData: userData,
      fabricatorData: fabricatorData,
      verificationData: verificationData,
    )) {
      return FabricatorAuthAccessState.approved;
    }

    if (isFabricatorRejectedUserRecords(
      userData: userData,
      fabricatorData: fabricatorData,
      verificationData: verificationData,
    )) {
      return FabricatorAuthAccessState.approvalRejected;
    }

    if (isFabricatorPendingApprovalUserRecords(
      userData: userData,
      fabricatorData: fabricatorData,
      verificationData: verificationData,
    )) {
      return FabricatorAuthAccessState.approvalPending;
    }

    return FabricatorAuthAccessState.verificationRequired;
  }

  Future<void> _syncCanonicalUserStatusIfNeeded({
    required String uid,
    required Map<String, dynamic>? userData,
    required Map<String, dynamic>? fabricatorData,
    required Map<String, dynamic>? verificationData,
  }) async {
    if (!isFabricatorRoleAllowed(userData)) return;

    final canonicalStatuses = buildFabricatorUserStatusFields(
      userData: userData,
      fabricatorData: fabricatorData,
      verificationData: verificationData,
    );
    final currentAccountStatus = normalizedFabricatorAccountStatus(userData);
    final currentVerificationStatus = normalizedFabricatorVerificationStatus(
      userData,
    );
    if (currentAccountStatus == canonicalStatuses['accountStatus'] &&
        currentVerificationStatus == canonicalStatuses['verificationStatus']) {
      return;
    }

    await _firestore.collection('users').doc(uid).set({
      'accountStatus': canonicalStatuses['accountStatus'],
      'verificationStatus': canonicalStatuses['verificationStatus'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
