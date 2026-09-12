import 'package:firebase_auth/firebase_auth.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/services/user_management_service.dart'
    show officeLoginEmailCandidates;

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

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
