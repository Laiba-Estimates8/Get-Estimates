import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:office_suite/firebase_options.dart';
import 'package:office_suite/features/user_management/domain/user_management_policy.dart';

/// Canonical, lowercased, space-stripped role key. The Firestore security
/// rules + `modulesForRoles` all key off this exact form.
String canonicalRole(String role) =>
    role.trim().toLowerCase().replaceAll(' ', '');

/// Returns the merged, de-duped list of canonical role keys for a user
/// document. Accepts the new `roles[]` array but falls back to a single
/// `role` field for legacy docs.
List<String> userRolesFromDoc(Map<String, dynamic>? data) {
  if (data == null) return const <String>[];
  final out = <String>[];
  final rawList = data['roles'];
  if (rawList is List) {
    for (final r in rawList) {
      if (r is String) {
        final k = canonicalRole(r);
        if (k.isNotEmpty && !out.contains(k)) out.add(k);
      }
    }
  }
  final primary = data['role'];
  if (primary is String) {
    final k = canonicalRole(primary);
    if (k.isNotEmpty && !out.contains(k)) out.add(k);
  }
  return out;
}

/// True when the user is (or includes) Field Sales Executive.
bool userDocHasFseRole(Map<String, dynamic>? data) =>
    userRolesFromDoc(data).contains('fse');

bool isFseRoleKey(String role) => canonicalRole(role) == 'fse';

/// Maps a role to its short department prefix used in Employee IDs.
String roleToPrefix(String role) {
  switch (role.trim().toLowerCase()) {
    case 'superadmin':
      return 'SA';
    case 'cto':
      return 'CTO';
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
    case 'finance':
      return 'FA';
    case 'finace':
      return 'FA';
    case 'technologydevelopment':
      return 'TD';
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

/// Work email domain for employees created with a company address.
const String kWorkEmailDomain = '@getestimates.pk';

/// Domains seen in Firebase Auth (including legacy HR typos). Login tries each
/// when the user enters a local part only, or a full address on one of these.
const List<String> kOfficeLoginDomains = [
  'getestimates.pk',
  'getstimates.pk',
  'getestimate.pk',
];

/// Legacy synthetic Firebase Auth domain (Employee-ID-only accounts).
const String kLegacyAuthEmailDomain = '@crm.pk';

/// Employee IDs: role prefix + digits, e.g. FSE202602210001.
bool looksLikeEmployeeId(String value) {
  final t = value.trim();
  if (t.isEmpty) return false;
  return RegExp(r'^[A-Za-z]{2,}\d+$').hasMatch(t);
}

/// Current Office Suite Employee ID format:
/// role prefix + YYYYMMDD + four random digits, e.g. MAG202605295140.
bool looksLikeGeneratedOfficeEmployeeId(String value, String role) {
  final t = value.trim().toUpperCase();
  if (t.isEmpty) return false;
  final prefix = roleToPrefix(role);
  return RegExp('^$prefix[0-9]{12}\$').hasMatch(t);
}

/// Derives the internal Firebase Auth email from an Employee ID.
/// Convention: {employeeId.toLowerCase()}@crm.pk
String employeeIdToEmail(String employeeId) =>
    '${employeeId.trim().toLowerCase()}$kLegacyAuthEmailDomain';

/// Resolves what the user typed into the Firebase Auth email used at login.
///
/// Prefer [officeLoginEmailCandidates] for sign-in (handles legacy typo domains).
String normalizeOfficeLoginEmail(String identifier) {
  final candidates = officeLoginEmailCandidates(identifier);
  return candidates.isEmpty ? '' : candidates.first;
}

/// All Firebase Auth emails to attempt for this login identifier (order matters).
List<String> officeLoginEmailCandidates(String identifier) {
  final value = identifier.trim().toLowerCase();
  if (value.isEmpty) return const [];

  if (value.contains('@')) {
    final parts = value.split('@');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
      return const [];
    }
    final local = parts[0];
    final domain = parts[1];
    final emails = <String>[value];
    if (kOfficeLoginDomains.contains(domain)) {
      for (final d in kOfficeLoginDomains) {
        final e = '$local@$d';
        if (!emails.contains(e)) emails.add(e);
      }
    }
    return emails;
  }

  if (looksLikeEmployeeId(value)) {
    return [employeeIdToEmail(value)];
  }

  return [for (final d in kOfficeLoginDomains) '$value@$d'];
}

/// Roles that are considered Office Suite employees.
///
/// The same Firestore `users` collection is shared with the Homeowner app
/// (`homeOwner` / `homeowner`), the Fabricator app (`fabricator`), and the
/// Get-Estimates admin panel (`admin`, `super_admin`, `support`,
/// `social_reporter`). Those identities are **not** office employees and
/// must not appear in Office Suite directory or KPIs.
const Set<String> kOfficeStaffRoles = {
  'superadmin',
  'cto',
  'operationsmanager',
  'admin',
  'mag',
  'magmanager',
  'salesmanager',
  'fse',
  'qc',
  'vettingofficer',
  'cx',
  'hr',
  'finance',
  'finace',
  'financeaccounts',
  'technologydevelopment',
};

/// Returns true if [role] identifies an Office Suite employee.
bool isOfficeStaffRole(String? role) {
  if (role == null) return false;
  return kOfficeStaffRoles.contains(role.trim().toLowerCase());
}

/// Super Admin and CTO — all modules, employee messaging, executive rules.
bool hasFullOfficeSuiteAccess(String? role) {
  if (role == null) return false;
  final r = canonicalRole(role);
  return r == 'superadmin' || r == 'cto';
}

bool canEditEmployeeJoinDate(String role) {
  return canManageOfficeUsers([role]);
}

/// Human-readable label for [role]. Accepts both canonical lowercase keys
/// (`superadmin`, `mag`, `fse`) and the PascalCase variants the create-user
/// form uses (`SuperAdmin`, `MAG`, `FSE`).
String officeRoleDisplayName(String role) {
  final key = role.trim().toLowerCase().replaceAll(' ', '');
  switch (key) {
    case 'superadmin':
      return 'Super Admin';
    case 'cto':
      return 'Chief Technology Officer (CTO)';
    case 'operationsmanager':
      return 'Operations Manager';
    case 'admin':
      return 'Admin';
    case 'mag':
      return 'Market Analysis & Growth';
    case 'magmanager':
      return 'Market Analysis & Growth Manager';
    case 'salesmanager':
      return 'Sales Manager';
    case 'fse':
      return 'Field Sales Executive';
    case 'qc':
      return 'Quality Control';
    case 'vettingofficer':
      return 'Vetting Officer';
    case 'cx':
      return 'Customer Experience';
    case 'hr':
      return 'Human Resources';
    case 'finance':
    case 'finace':
    case 'financeaccounts':
      return 'Finance & Accounts';
    case 'technologydevelopment':
      return 'Technology Development';
    default:
      return role;
  }
}

class UserManagementService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> _requireUserManager() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final profile = uid == null
        ? null
        : (await _db.collection('users').doc(uid).get()).data();
    if (!canManageOfficeUserDocument(profile)) {
      throw StateError(
        'Only CTO, Admin, and Super Admin can manage users and roles.',
      );
    }
  }

  bool _isOfficeStaffDoc(Map<String, dynamic>? data) {
    final roles = userRolesFromDoc(data);
    if (roles.isEmpty) return false;

    for (final role in roles) {
      if (kOfficeStaffRoles.contains(role)) {
        return true;
      }
    }

    return false;
  }

  /// Returns a stream of **all** user documents (homeowners, fabricators,
  /// admin-panel users, office staff). Prefer [getOfficeStaffStream] for any
  /// Office Suite employee directory or KPI.
  Stream<QuerySnapshot<Map<String, dynamic>>> getUsersStream() =>
      _db.collection('users').snapshots();

  /// Returns office-staff user documents, supporting both legacy single `role`
  /// storage and multi-role `roles` arrays with inconsistent casing.
  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
  getOfficeStaffStream() => _db
      .collection('users')
      .snapshots()
      .map(
        (snap) => snap.docs
            .where((doc) => _isOfficeStaffDoc(doc.data()))
            .toList(growable: false),
      );

  /// Fetches a single user document by uid.
  Future<DocumentSnapshot<Map<String, dynamic>>> getUser(String uid) =>
      _db.collection('users').doc(uid).get();

  /// Watches a single user document by uid.
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchUser(String uid) =>
      _db.collection('users').doc(uid).snapshots();

  /// Creates a new Firebase Auth user (without signing out the currently
  /// logged-in admin) and writes a document to the `users` collection.
  ///
  /// If [email] is provided (non-empty), it becomes the employee's actual
  /// login email. Otherwise, a synthetic `[employeeId]@crm.pk` email is used
  /// for backward compatibility with the Employee-ID-only login flow.
  ///
  /// Uses a secondary [FirebaseApp] instance so the admin session is preserved.
  Future<String> createUser({
    required String name,
    required String role,
    required String employeeId,
    required String password,
    List<String> roles = const <String>[],
    String email = '',
    String phone = '',
    DateTime? dateOfBirth,
    double baseSalary = 0,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    await _requireUserManager();
    final loginEmail = normalizedEmail.isNotEmpty
        ? normalizedEmail
        : employeeIdToEmail(employeeId);

    // Office Suite roles are stored as canonical lowercase keys so the
    // Firestore security rules (which match `userRole() in [...]`) and the
    // role-based routing (`modulesForRole`) all agree on the value. The
    // create-user form passes PascalCase labels like 'SuperAdmin', 'MAG',
    // 'FSE'; normalize them before writing.
    final normalizedRole = canonicalRole(role);
    // Build the canonical, de-duped roles list, primary first.
    final canonicalRoles = <String>[normalizedRole];
    for (final r in roles) {
      final k = canonicalRole(r);
      if (k.isEmpty || canonicalRoles.contains(k)) continue;
      canonicalRoles.add(k);
    }

    FirebaseApp? secondaryApp;
    try {
      final appName = 'userCreation_${DateTime.now().millisecondsSinceEpoch}';
      secondaryApp = await Firebase.initializeApp(
        name: appName,
        options: DefaultFirebaseOptions.currentPlatform,
      );

      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

      UserCredential? credential;
      var adopted = false;
      try {
        credential = await secondaryAuth.createUserWithEmailAndPassword(
          email: loginEmail,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          // A Firebase Auth account already exists for this email — most
          // likely because a previous employee profile (Firestore doc) was
          // deleted but the Auth account was left intact. Adopt that account
          // by signing in with the provided password and re-attaching a fresh
          // Firestore profile.
          try {
            credential = await secondaryAuth.signInWithEmailAndPassword(
              email: loginEmail,
              password: password,
            );
            adopted = true;
          } on FirebaseAuthException catch (_) {
            throw 'An account with $loginEmail already exists in Firebase '
                'Auth but the password does not match. Reset the password '
                'in the Firebase Console (or pick a different email) and try '
                'again.';
          }
        } else {
          rethrow;
        }
      }

      final uid = credential.user!.uid;

      final payload = <String, dynamic>{
        'uid': uid,
        'name': name,
        'fullName': name,
        'role': normalizedRole,
        'roles': canonicalRoles,
        'employeeId': employeeId,
        'email': loginEmail,
        'phone': phone,
        if (dateOfBirth != null) ...{
          'dateOfBirth': dateOfBirth,
          'dob': dateOfBirth,
          'birthday': dateOfBirth,
        },
        'baseSalary': baseSalary,
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      // Avoid reading a brand-new users/{uid} doc before creation: production
      // rules allow the eventual create for office admins/executives, but a
      // pre-read on a missing profile can be denied. For a brand-new auth
      // account we stamp createdAt immediately; for an adopted account we
      // merge without touching createdAt so any existing profile keeps it.
      if (!adopted) {
        payload['createdAt'] = FieldValue.serverTimestamp();
      }

      await _db
          .collection('users')
          .doc(uid)
          .set(payload, SetOptions(merge: adopted));

      await secondaryAuth.signOut();

      return uid;
    } finally {
      await secondaryApp?.delete();
    }
  }

  /// Updates a subset of a user's Firestore profile fields.
  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    const selfFields = {
      'fullName',
      'name',
      'city',
      'phoneE164',
      'phoneNumber',
      'phone',
      'photoUrl',
      'profileImageUrl',
      'photoStoragePath',
      'updatedAt',
      'fcmTokens',
      'fcmTokenLastUpdatedAt',
      'savedDesignStrings',
      'contactEmail',
      'about',
      'cnic',
      'address',
      'bankName',
      'accountNumber',
      'dateOfBirth',
      'dob',
      'birthday',
    };
    if (uid != FirebaseAuth.instance.currentUser?.uid ||
        !data.keys.every(selfFields.contains)) {
      await _requireUserManager();
    }
    final payload = Map<String, dynamic>.from(data);
    payload['updatedAt'] = FieldValue.serverTimestamp();
    await _db.collection('users').doc(uid).update(payload);
  }

  /// Replaces legacy/name-based employee IDs with the generated Office Suite
  /// format while preserving the previous value as an alias for history.
  Future<String?> repairEmployeeIdIfNeeded({
    required String uid,
    required Map<String, dynamic> data,
  }) async {
    final role = (data['role'] as String? ?? '').trim();
    await _requireUserManager();
    if (role.isEmpty) return null;
    final current = (data['employeeId'] as String? ?? '').trim();
    if (looksLikeGeneratedOfficeEmployeeId(current, role)) return null;

    final next = generateEmployeeId(role);
    final payload = <String, dynamic>{
      'employeeId': next,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (current.isNotEmpty) {
      payload['previousEmployeeIds'] = FieldValue.arrayUnion([current]);
    }
    await _db.collection('users').doc(uid).update(payload);
    return next;
  }

  /// Soft-deletes a user by marking them inactive.
  Future<void> deactivateUser(String uid) async {
    await _requireUserManager();
    await _db.collection('users').doc(uid).update({'isActive': false});
  }

  /// Reactivates a previously deactivated user.
  Future<void> reactivateUser(String uid) async {
    await _requireUserManager();
    await _db.collection('users').doc(uid).update({'isActive': true});
  }

  /// Hard-deletes the Firestore profile for [uid]. The Firebase Auth account
  /// is intentionally left behind — security rules will deny it any access
  /// once its `users/{uid}` doc is gone. Auth records can be removed from the
  /// Firebase Console if needed.
  Future<void> deleteUser(String uid) async {
    await _requireUserManager();
    await _db.collection('users').doc(uid).delete();
  }

  /// Returns true if [data] looks like a legacy demo / portal-seeded employee
  /// record. Used by the Employees screen "Clean up" banner.
  ///
  /// Heuristics:
  ///   1. `employeeId` matches one of the old portal shortcut codes
  ///      (`mag`, `vet`, `superadmin`, `admin`, etc.).
  ///   2. `email` ends in `@crm.pk` — the synthetic domain that the old
  ///      portal sign-in used.
  static bool isLegacyDemoEmployee(Map<String, dynamic> data) {
    final empId = (data['employeeId'] as String? ?? '').trim().toLowerCase();
    const demoIds = {
      'mag',
      'vet',
      'cx',
      'fse',
      'qc',
      'admin',
      'superadmin',
      'salesmanager',
      'hr',
      'finance',
      'finace',
      'operationsmanager',
      'magmanager',
      'vettingofficer',
      'financeaccounts',
    };
    if (demoIds.contains(empId)) return true;
    final email = (data['email'] as String? ?? '').trim().toLowerCase();
    if (email.endsWith('@crm.pk')) return true;
    return false;
  }
}
