import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/services/user_management_service.dart'
    show
        UserManagementService,
        generateEmployeeId,
        kOfficeStaffRoles,
        officeLoginEmailCandidates;

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Default password for all bootstrap and newly-created employees.
  static const String _kDefaultPassword = '123456';

  /// Real-email accounts that are auto-provisioned as Super Admin on first
  /// login using [_kDefaultPassword]. Map: email → display name.
  ///
  /// Only emails in this list get auto-created. Every other employee must be
  /// added by Super Admin or HR via Create User screen.
  static const Map<String, String> _kBootstrapSuperAdmins = {
    'burhansharif@getestimates.pk': 'Burhan Sharif',
  };

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  void _logAuthFlow(
    String outcome, {
    required String action,
    String? uid,
    String? email,
    String? employeeId,
    Map<String, Object?> fields = const <String, Object?>{},
    Object? error,
    StackTrace? stackTrace,
  }) {
    final payload = <String, Object?>{
      'feature': 'auth',
      'route': '/auth',
      'action': action,
      'outcome': outcome,
      'traceId': OfficeSuiteLogger.ensureTraceId('auth'),
      if (uid != null && uid.trim().isNotEmpty) 'uid': uid.trim(),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      if (employeeId != null && employeeId.trim().isNotEmpty)
        'employeeId': employeeId.trim(),
      ...fields,
    };
    if (error != null) {
      OfficeSuiteLogger.error(
        'auth_flow',
        payload,
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    OfficeSuiteLogger.info('auth_flow', payload);
  }

  /// Signs in with the employee's **work email** (same as Create User / HR list).
  ///
  /// Accepts a full address or local part only (`jane` → `jane@getestimates.pk`).
  /// Legacy Employee-ID-only Auth accounts (`{id}@crm.pk`) still work when the
  /// user enters their Employee ID with no `@`.
  Future<UserCredential?> signInWithEmployeeId({
    required String employeeId,
    required String password,
  }) async {
    final raw = employeeId.trim();
    if (raw.isEmpty) {
      throw 'Work email is required.';
    }

    final candidates = officeLoginEmailCandidates(raw);
    _logAuthFlow(
      'start',
      action: 'sign_in_with_employee_id',
      employeeId: raw.contains('@') ? null : raw,
      email: raw.contains('@') ? raw : null,
      fields: <String, Object?>{'candidateCount': candidates.length},
    );
    if (candidates.isEmpty) {
      throw 'Enter a valid work email (e.g. jane@getestimates.pk or jane).';
    }

    final trimmedPassword = password.trim();
    FirebaseAuthException? lastError;

    for (final email in candidates) {
      try {
        _logAuthFlow('attempt', action: 'sign_in_candidate', email: email);
        if (_isBootstrapSuperAdmin(email, trimmedPassword)) {
          return await _bootstrapSuperAdminSignIn(email: email);
        }
        return await _auth.signInWithEmailAndPassword(
          email: email,
          password: trimmedPassword,
        );
      } on FirebaseAuthException catch (e) {
        lastError = e;
        if (e.code == 'too-many-requests' || e.code == 'user-disabled') {
          throw _handleAuthException(e);
        }
      }
    }

    if (lastError != null) throw _handleAuthException(lastError);
    throw 'Invalid work email or password.';
  }

  Future<UserCredential?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) => _signIn(email: email.trim().toLowerCase(), password: password.trim());

  Future<UserCredential?> _signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedPassword = password.trim();
    _logAuthFlow('start', action: 'sign_in_with_email', email: normalizedEmail);

    if (_isBootstrapSuperAdmin(normalizedEmail, trimmedPassword)) {
      return _bootstrapSuperAdminSignIn(email: normalizedEmail);
    }

    try {
      return await _auth.signInWithEmailAndPassword(
        email: normalizedEmail,
        password: trimmedPassword,
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'An unexpected error occurred. Please try again.';
    }
  }

  bool _isBootstrapSuperAdmin(String email, String password) {
    if (password != _kDefaultPassword) return false;
    return _kBootstrapSuperAdmins.containsKey(email);
  }

  /// Auto-provisions a Super Admin account for the configured bootstrap email
  /// on first login, then signs in. Subsequent logins just sign in.
  ///
  /// Also performs a one-shot cleanup the first time the bootstrap account
  /// is present so that any legacy office-staff `users` docs left over from
  /// earlier seeding are removed, leaving only this Super Admin.
  Future<UserCredential?> _bootstrapSuperAdminSignIn({
    required String email,
  }) async {
    UserCredential? cred;

    try {
      cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: _kDefaultPassword,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code != 'user-not-found' && e.code != 'invalid-credential') {
        throw _handleAuthException(e);
      }
    }

    if (cred == null) {
      try {
        cred = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: _kDefaultPassword,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          try {
            cred = await _auth.signInWithEmailAndPassword(
              email: email,
              password: _kDefaultPassword,
            );
          } on FirebaseAuthException catch (retryError) {
            throw _handleAuthException(retryError);
          }
        } else {
          throw _handleAuthException(e);
        }
      } catch (_) {
        throw 'An unexpected error occurred. Please try again.';
      }
    }

    final uid = cred.user!.uid;
    final displayName = _kBootstrapSuperAdmins[email] ?? 'Super Admin';

    // Preserve the existing employeeId if it already looks like a real SA id
    // (so we don't keep regenerating it on every sign-in). The very first
    // bootstrap may have left it equal to the UID — replace that with a
    // proper SA-prefixed Employee ID.
    String resolvedEmployeeId = uid;
    try {
      final existing = await _db.collection('users').doc(uid).get();
      final existingData = existing.data() ?? <String, dynamic>{};
      final existingEid = (existingData['employeeId'] as String? ?? '').trim();
      final looksLikeSaId = existingEid.toUpperCase().startsWith('SA');
      if (existingEid.isNotEmpty && existingEid != uid && looksLikeSaId) {
        resolvedEmployeeId = existingEid;
      } else {
        resolvedEmployeeId = generateEmployeeId('superadmin');
      }
    } catch (e, st) {
      _logAuthFlow(
        'error',
        action: 'bootstrap_resolve_employee_id',
        uid: uid,
        email: email,
        error: e,
        stackTrace: st,
      );
      resolvedEmployeeId = generateEmployeeId('superadmin');
    }

    try {
      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'name': displayName,
        'fullName': displayName,
        'role': 'superadmin',
        'employeeId': resolvedEmployeeId,
        'email': email,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      _logAuthFlow(
        'success',
        action: 'bootstrap_upsert_user_doc',
        uid: uid,
        email: email,
        employeeId: resolvedEmployeeId,
      );
    } catch (e, st) {
      _logAuthFlow(
        'error',
        action: 'bootstrap_upsert_user_doc',
        uid: uid,
        email: email,
        employeeId: resolvedEmployeeId,
        error: e,
        stackTrace: st,
      );
    }

    await _cleanupLegacyOfficeStaff(keepUid: uid);

    return cred;
  }

  /// Removes only **legacy demo accounts** and **extra Super Admin records**
  /// from the office-staff `users` collection. Legitimately created HR / MAG
  /// / FSE / etc. employees are **never** touched — only the bootstrap Super
  /// Admin should ever sit in the `superadmin` role, every other office-staff
  /// user is preserved as-is.
  ///
  /// Safe to call on every bootstrap sign-in; it is idempotent once the
  /// directory is clean.
  Future<void> _cleanupLegacyOfficeStaff({required String keepUid}) async {
    try {
      final snap = await _db
          .collection('users')
          .where('role', whereIn: kOfficeStaffRoles.toList())
          .get();

      final toDelete = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
      for (final doc in snap.docs) {
        if (doc.id == keepUid) continue;
        final data = doc.data();
        final email = (data['email'] as String? ?? '').trim().toLowerCase();
        final role = (data['role'] as String? ?? '').trim().toLowerCase();

        // Preserve every additional bootstrap-configured Super Admin (if
        // we ever add more here in the future).
        if (_kBootstrapSuperAdmins.containsKey(email)) continue;

        final isLegacyDemo = UserManagementService.isLegacyDemoEmployee(data);
        // Anyone else carrying the superadmin role is a stray / legacy SA
        // and must be removed: only bootstrap-listed SAs are allowed.
        final isStraySuperAdmin = role == 'superadmin';

        if (isLegacyDemo || isStraySuperAdmin) {
          toDelete.add(doc);
        }
      }

      if (toDelete.isEmpty) return;

      final batch = _db.batch();
      var ops = 0;
      for (final doc in toDelete) {
        batch.delete(doc.reference);
        ops++;
        if (ops >= 400) break;
      }
      await batch.commit();
      _logAuthFlow(
        'success',
        action: 'cleanup_legacy_office_staff',
        uid: keepUid,
        fields: <String, Object?>{'deletedCount': ops},
      );
    } catch (e, st) {
      _logAuthFlow(
        'error',
        action: 'cleanup_legacy_office_staff',
        uid: keepUid,
        error: e,
        stackTrace: st,
      );
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw 'Error signing out. Please try again.';
    }
  }

  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account for this work email. Ask HR to confirm you were added '
            'with this email in Office Suite.';
      case 'wrong-password':
        return 'Incorrect password. New accounts usually use 123456 unless HR '
            'gave you another.';
      case 'invalid-email':
        return 'Invalid work email address.';
      case 'user-disabled':
        return 'This account has been deactivated. Contact your admin.';
      case 'too-many-requests':
        return 'Too many failed attempts. Wait about 15 minutes, then try again '
            'with your full work email and password.';
      case 'invalid-credential':
        return 'Invalid work email or password.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled.';
      default:
        return e.message ?? 'Authentication error. Please try again.';
    }
  }
}
