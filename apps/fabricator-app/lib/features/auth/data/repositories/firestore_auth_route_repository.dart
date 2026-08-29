import 'package:app/core/fabricator/fabricator_account_state.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/repositories/auth_route_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

String resolveArchitectVerificationStatus({
  Map<String, dynamic>? verificationData,
  Map<String, dynamic>? userData,
}) {
  String normalized(Object? value) =>
      value
          ?.toString()
          .trim()
          .toLowerCase()
          .replaceAll('-', '_')
          .replaceAll(' ', '_') ??
      '';

  String canonical(Object? value) {
    return switch (normalized(value)) {
      'approved' || 'active' || 'verified' => 'approved',
      'pending' || 'verification_pending' || 'pending_approval' => 'pending',
      'rejected' || 'verification_rejected' || 'declined' => 'rejected',
      _ => '',
    };
  }

  // The dedicated verification record is the approval authority. Fall back
  // to the shared user status only for older records created before both
  // documents were kept in sync by Office Suite.
  for (final value in <Object?>[
    verificationData?['status'],
    verificationData?['verificationStatus'],
    verificationData?['accountStatus'],
  ]) {
    final status = canonical(value);
    if (status.isNotEmpty) return status;
  }
  for (final value in <Object?>[
    userData?['verificationStatus'],
    userData?['accountStatus'],
  ]) {
    final status = canonical(value);
    if (status.isNotEmpty) return status;
  }
  return '';
}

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
    // The role is persisted at role selection time. Read that value first so
    // the shared phone/OTP/sign-in flow cannot fall back to fabricator routing
    // after the app is restarted or the auth draft is recreated.
    final persistedRole = LocalStorageService.instance.selectedAuthRole;
    final resolvedUid = uid ?? _auth.currentUser?.uid;
    String? firebaseRole;
    final firebaseRoles = <String>{};
    if (resolvedUid != null && resolvedUid.isNotEmpty) {
      try {
        final userData = await _firestore
            .collection('users')
            .doc(resolvedUid)
            .get();
        final data = userData.data() ?? const <String, dynamic>{};
        final role = data['role']?.toString().trim().toLowerCase();
        if (role == 'architect' || role == 'fabricator') {
          firebaseRole = role;
          firebaseRoles.add(role!);
        }
        for (final value in data['roles'] as List? ?? const <Object>[]) {
          final roleValue = value.toString().trim().toLowerCase();
          if (roleValue == 'architect' || roleValue == 'fabricator') {
            firebaseRoles.add(roleValue);
          }
        }
      } catch (_) {
        // Local role remains the fallback while Firebase is unavailable.
      }
    }
    // Role selection is the source of truth during the shared phone session.
    // The generic phone profile sync may still contain a legacy fabricator
    // role, so do not let it route an architect into the fabricator shell.
    // Firebase is authoritative once a user has authenticated. The local
    // selection is only used before the account document exists (for example
    // during the first signup screens).
    final activeRole =
        persistedRole != null &&
            firebaseRoles.contains(persistedRole.trim().toLowerCase())
        ? persistedRole.trim().toLowerCase()
        : firebaseRole ??
              (firebaseRoles.length == 1
                  ? firebaseRoles.single
                  : persistedRole);
    final selectedRole = switch (activeRole) {
      'architect' => AuthUserRole.architect,
      'fabricator' => AuthUserRole.fabricator,
      _ => getIt<LoadAuthSignUpDraftUseCase>()().role,
    };
    if (selectedRole == AuthUserRole.architect) {
      if (resolvedUid == null || resolvedUid.isEmpty) {
        return AppRouter.architectVerification;
      }
      try {
        final userDocument = await _firestore
            .collection('users')
            .doc(resolvedUid)
            .get();
        final verificationDocument = await _firestore
            .collection('architect_verification')
            .doc(resolvedUid)
            .get();
        final verificationStatus = resolveArchitectVerificationStatus(
          verificationData: verificationDocument.data(),
          userData: userDocument.data(),
        );
        if (verificationStatus == 'approved') {
          return AppRouter.architectWorkspace;
        }
        // Verification is an action-level restriction. Do not strand a
        // signed-in Designer on verification after restart; the workspace
        // remains browsable and protected actions show the status sheet.
        return AppRouter.architectWorkspace;
      } catch (_) {
        // A temporary status lookup failure must not turn a signed-in user
        // into a verification redirect on restart.
        return AppRouter.architectWorkspace;
      }
    }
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

    try {
      await _firestore.collection('users').doc(uid).set({
        'accountStatus': canonicalStatuses['accountStatus'],
        'verificationStatus': canonicalStatuses['verificationStatus'],
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      // Verification documents are authoritative. A stale or temporarily
      // unavailable compatibility mirror must not block startup routing.
      FabricatorLogger.warning('canonical_user_status_mirror_deferred', {
        'feature': 'auth',
        'route': 'auth_gate',
        'uid': uid,
        'errorCode': error.code,
      });
    }
  }
}
