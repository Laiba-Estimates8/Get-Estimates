import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:office_suite/services/user_management_service.dart'
    show employeeIdToEmail;
import 'package:office_suite/services/seed_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String _kPortalPassword = '1234';
  // Firebase requires ≥6 chars; we store this internally for portal accounts.
  static const String _kPortalFirebasePassword = 'portal@12345678';

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Sign in using an Employee ID + password.
  /// Derives the Firebase Auth email as [employeeId]@crm.pk internally.
  Future<UserCredential?> signInWithEmployeeId({
    required String employeeId,
    required String password,
  }) async {
    final normalizedEmployeeId = employeeId.trim().toLowerCase();
    final email = employeeIdToEmail(normalizedEmployeeId);
    return _signIn(
      email: email,
      password: password,
      employeeId: normalizedEmployeeId,
    );
  }

  Future<UserCredential?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) =>
      _signIn(email: email, password: password);

  Future<UserCredential?> _signIn({
    required String email,
    required String password,
    String? employeeId,
  }) async {
    final isPortalLogin = _canTryPortalSeed(
      employeeId: employeeId,
      password: password,
    );

    if (isPortalLogin) {
      // Portal login: create-or-sign-in directly (no secondary app needed).
      return _portalSignIn(email: email.trim(), employeeId: employeeId!);
    }

    try {
      return await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      // Dev convenience: if demo users are missing in Auth, seed and retry once.
      if (_canTryDemoSeed(e: e, email: email, password: password)) {
        try {
          await SeedService().seedDemoUsers();
          return await _auth.signInWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );
        } on FirebaseAuthException catch (retryError) {
          throw _handleAuthException(retryError);
        }
      }
      throw _handleAuthException(e);
    } catch (e) {
      throw 'An unexpected error occurred. Please try again.';
    }
  }

  /// Handles portal accounts (superadmin, admin, mag, etc.).
  /// Creates the Firebase Auth user + Firestore doc on first login,
  /// then signs in. On subsequent logins it just signs in.
  Future<UserCredential?> _portalSignIn({
    required String email,
    required String employeeId,
  }) async {
    // 1. Try signing in (account may already exist from a previous login).
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: _kPortalFirebasePassword,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code != 'user-not-found' && e.code != 'invalid-credential') {
        throw _handleAuthException(e);
      }
    }

    // 2. Account doesn't exist — create it directly with primary auth.
    //    createUserWithEmailAndPassword also signs the user in.
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: _kPortalFirebasePassword,
      );

      final uid = cred.user!.uid;
      final role = _portalRoleForEmployeeId(employeeId) ?? 'fse';

      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'name': _portalDisplayName(employeeId),
        'fullName': _portalDisplayName(employeeId),
        'role': role,
        'employeeId': employeeId,
        'email': email,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return cred;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        // Race condition: retry sign-in.
        try {
          return await _auth.signInWithEmailAndPassword(
            email: email,
            password: _kPortalFirebasePassword,
          );
        } on FirebaseAuthException catch (retryError) {
          throw _handleAuthException(retryError);
        }
      }
      throw _handleAuthException(e);
    } catch (_) {
      throw 'An unexpected error occurred. Please try again.';
    }
  }

  bool _canTryPortalSeed({
    required String? employeeId,
    required String password,
  }) {
    if (employeeId == null || employeeId.trim().isEmpty) return false;
    if (password != _kPortalPassword) return false;
    return _portalRoleForEmployeeId(employeeId) != null;
  }

  String? _portalRoleForEmployeeId(String employeeId) {
    switch (employeeId.trim().toLowerCase()) {
      case 'superadmin':
        return 'superadmin';
      case 'admin':
        return 'admin';
      case 'mag':
        return 'mag';
      case 'vet':
        return 'vettingofficer';
      case 'cx':
        return 'cx';
      case 'fse':
        return 'fse';
      case 'salesmanager':
        return 'salesmanager';
      case 'finace':
      case 'finance':
        return 'financeaccounts';
      case 'hr':
        return 'hr';
      default:
        return null;
    }
  }

  String _portalDisplayName(String employeeId) {
    switch (employeeId) {
      case 'superadmin':
        return 'Super Admin';
      case 'admin':
        return 'Admin';
      case 'mag':
        return 'MA&G';
      case 'vet':
        return 'Vetting Officer';
      case 'cx':
        return 'Customer Experience';
      case 'fse':
        return 'Field Sales Executive';
      case 'salesmanager':
        return 'Sales Manager';
      case 'finace':
      case 'finance':
        return 'Finance & Accounts';
      case 'hr':
        return 'Human Resources';
      default:
        return 'Portal User';
    }
  }

  bool _canTryDemoSeed({
    required FirebaseAuthException e,
    required String email,
    required String password,
  }) {
    if (!kDebugMode) return false;
    final code = e.code;
    final shouldRetryOnCode =
        code == 'user-not-found' || code == 'invalid-credential';
    if (!shouldRetryOnCode) return false;
    final normalizedEmail = email.trim().toLowerCase();
    if (!normalizedEmail.endsWith('@crm.pk')) return false;
    return password == '12345678';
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
        return 'No employee found with this ID. Check the ID and try again.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'invalid-email':
        return 'Invalid Employee ID format.';
      case 'user-disabled':
        return 'This account has been deactivated. Contact your admin.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please try again later.';
      case 'invalid-credential':
        return 'Invalid Employee ID or password.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled.';
      default:
        return e.message ?? 'Authentication error. Please try again.';
    }
  }
}
