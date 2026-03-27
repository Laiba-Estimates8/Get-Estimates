import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:office_suite/firebase_options.dart';

/// Maps a role to its short department prefix used in Employee IDs.
String roleToPrefix(String role) {
  switch (role.trim().toLowerCase()) {
    case 'superadmin':
      return 'SA';
    case 'admin':
    case 'operationsmanager':
      return 'ADM';
    case 'mag':
    case 'magmanager':
      return 'MAG';
    case 'salesmanager':
      return 'SM';
    case 'fse':
      return 'FSE';
    case 'qc':
      return 'QC';
    case 'vettingofficer':
      return 'VET';
    case 'cx':
      return 'CX';
    case 'hr':
      return 'HR';
    case 'financeaccounts':
      return 'FA';
    default:
      return 'EMP';
  }
}

/// Generates an Employee ID in the format: [PREFIX][YYYYMMDD][4RandomDigits]
/// e.g. FSE202602214821
String generateEmployeeId(String role) {
  final prefix = roleToPrefix(role);
  final now = DateTime.now();
  final datePart =
      '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
  final randomPart = (1000 + Random().nextInt(9000)).toString();
  return '$prefix$datePart$randomPart';
}

/// Derives the internal Firebase Auth email from an Employee ID.
/// Convention: {employeeId.toLowerCase()}@crm.pk
String employeeIdToEmail(String employeeId) =>
    '${employeeId.trim().toLowerCase()}@crm.pk';

class UserManagementService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Returns a stream of all user documents.
  Stream<QuerySnapshot<Map<String, dynamic>>> getUsersStream() =>
      _db.collection('users').snapshots();

  /// Fetches a single user document by uid.
  Future<DocumentSnapshot<Map<String, dynamic>>> getUser(String uid) =>
      _db.collection('users').doc(uid).get();

  /// Creates a new Firebase Auth user (without signing out the currently
  /// logged-in admin) and writes a document to the `users` collection.
  ///
  /// Uses a secondary [FirebaseApp] instance so the admin session is preserved.
  Future<String> createUser({
    required String name,
    required String role,
    required String employeeId,
    required String password,
    String phone = '',
    double baseSalary = 0,
  }) async {
    final email = employeeIdToEmail(employeeId);

    FirebaseApp? secondaryApp;
    try {
      // Unique name prevents collision if the method is called rapidly.
      final appName = 'userCreation_${DateTime.now().millisecondsSinceEpoch}';
      secondaryApp = await Firebase.initializeApp(
        name: appName,
        options: DefaultFirebaseOptions.currentPlatform,
      );

      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = credential.user!.uid;

      // Write user profile to Firestore.
      await _db.collection('users').doc(uid).set({
        'uid': uid,
        'name': name,
        'fullName': name,
        'role': role,
        'employeeId': employeeId,
        'email': email,
        'phone': phone,
        'baseSalary': baseSalary,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Sign out from the secondary app immediately.
      await secondaryAuth.signOut();

      return uid;
    } finally {
      // Always clean up the secondary app.
      await secondaryApp?.delete();
    }
  }

  /// Updates a subset of a user's Firestore profile fields.
  Future<void> updateUserProfile(
    String uid,
    Map<String, dynamic> data,
  ) async {
    final payload = Map<String, dynamic>.from(data);
    payload['updatedAt'] = FieldValue.serverTimestamp();
    await _db.collection('users').doc(uid).update(payload);
  }

  /// Soft-deletes a user by marking them inactive.
  Future<void> deactivateUser(String uid) =>
      _db.collection('users').doc(uid).update({'isActive': false});

  /// Reactivates a previously deactivated user.
  Future<void> reactivateUser(String uid) =>
      _db.collection('users').doc(uid).update({'isActive': true});
}
