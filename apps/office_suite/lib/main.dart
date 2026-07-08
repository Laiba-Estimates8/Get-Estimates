import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/firebase_options.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/screens/login_screen.dart';
import 'package:office_suite/screens/super_admin_dashboard.dart';
import 'package:office_suite/screens/cto_dashboard.dart';
import 'package:office_suite/screens/operations_manager_dashboard.dart';
import 'package:office_suite/screens/mag_dashboard.dart';
import 'package:office_suite/screens/sales_manager_dashboard.dart';
import 'package:office_suite/screens/fse_dashboard.dart';
import 'package:office_suite/screens/qc_dashboard.dart';
import 'package:office_suite/screens/vetting_officer_dashboard.dart';
import 'package:office_suite/screens/cx_dashboard.dart';
import 'package:office_suite/screens/hr_dashboard.dart';
import 'package:office_suite/screens/finance_dashboard.dart';
import 'package:office_suite/screens/technology_development_dashboard.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/widgets/app_logo.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';

void _logBootstrapEvent(
  String outcome, {
  required String action,
  Map<String, Object?> fields = const <String, Object?>{},
  Object? error,
  StackTrace? stackTrace,
}) {
  final payload = <String, Object?>{
    'feature': 'auth',
    'route': '/auth',
    'action': action,
    'outcome': outcome,
    'traceId': OfficeSuiteLogger.ensureTraceId('bootstrap'),
    ...fields,
  };
  if (error != null) {
    OfficeSuiteLogger.error(
      'auth_bootstrap',
      payload,
      error: error,
      stackTrace: stackTrace,
    );
    return;
  }
  OfficeSuiteLogger.info('auth_bootstrap', payload);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    _logBootstrapEvent(
      'error',
      action: 'flutter_error',
      error: details.exception,
      stackTrace: details.stack,
      fields: <String, Object?>{
        'exceptionType': details.exception.runtimeType.toString(),
      },
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    _logBootstrapEvent(
      'error',
      action: 'platform_dispatcher_error',
      error: error,
      stackTrace: stack,
    );
    return true;
  };

  Object? firebaseError;
  StackTrace? firebaseStack;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final app = Firebase.app();
    _logBootstrapEvent(
      'success',
      action: 'firebase_initialize',
      fields: <String, Object?>{
        'appName': app.name,
        'projectId': app.options.projectId,
        'appId': app.options.appId,
        'authDomain': app.options.authDomain,
        'storageBucket': app.options.storageBucket,
        'isDefaultApp': app.name == defaultFirebaseAppName,
      },
    );
  } catch (e, st) {
    firebaseError = e;
    firebaseStack = st;
    _logBootstrapEvent(
      'error',
      action: 'firebase_initialize',
      error: e,
      stackTrace: firebaseStack,
    );
  }

  if (firebaseError != null) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SelectableText(
                'Firebase could not initialize.\n\n$firebaseError',
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
        ),
      ),
    );
    return;
  }

  runApp(const MyApp());
}

/// App-wide scroll behavior.
///
/// Flutter's default [MaterialScrollBehavior] excludes [PointerDeviceKind.mouse]
/// from its [dragDevices] set, so on Flutter web users cannot click-and-drag a
/// scrollable with a mouse. We also keep trackpad + touch enabled so every
/// pointer kind scrolls every page.
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
  };
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Office Suite',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      scrollBehavior: const _AppScrollBehavior(),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  static const int _officeRoleChunkSize = 10;

  void _logAuthFlow(
    String outcome, {
    required String action,
    User? user,
    String? email,
    String? role,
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
      if (user != null) 'uid': user.uid,
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      if (role != null && role.trim().isNotEmpty) 'role': role.trim(),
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

  void _logDirectoryLookup(
    String outcome, {
    required String lookupType,
    required List<String> roles,
    String? email,
    String? employeeId,
    int? resultCount,
    Object? error,
    StackTrace? stackTrace,
  }) {
    final payload = <String, Object?>{
      'feature': 'auth',
      'route': '/auth',
      'collection': 'users',
      'operation': 'lookup_office_user',
      'lookupType': lookupType,
      'roles': roles,
      'traceId': OfficeSuiteLogger.ensureTraceId('auth'),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      if (employeeId != null && employeeId.trim().isNotEmpty)
        'employeeId': employeeId.trim(),
      'resultCount': resultCount,
    };
    if (error != null) {
      OfficeSuiteLogger.error(
        'firestore_query_error',
        payload,
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    final event = outcome == 'start'
        ? 'firestore_query_start'
        : outcome == 'empty'
        ? 'firestore_query_empty'
        : 'firestore_query_success';
    OfficeSuiteLogger.info(event, payload);
  }

  String? _employeeIdFromEmail(User user) {
    final email = user.email?.trim().toLowerCase();
    if (email == null || email.isEmpty) return null;
    final at = email.indexOf('@');
    if (at <= 0) return null;
    final local = email.substring(0, at).trim();
    if (local.isEmpty) return null;
    return local.toUpperCase();
  }

  String? _roleFromEmployeeId(String employeeId) {
    final m = RegExp(r'^[A-Za-z]+').firstMatch(employeeId.trim());
    final prefix = (m?.group(0) ?? '').toUpperCase();
    switch (prefix) {
      case 'SA':
        return 'superadmin';
      case 'CTO':
        return 'cto';
      case 'ADM':
        return 'admin';
      case 'MAG':
        return 'mag';
      case 'SM':
        return 'salesmanager';
      case 'FSE':
        return 'fse';
      case 'QC':
        return 'qc';
      case 'VET':
        return 'vettingofficer';
      case 'CX':
        return 'cx';
      case 'HR':
        return 'hr';
      case 'FA':
        return 'financeaccounts';
      case 'TD':
        return 'technologydevelopment';
      default:
        return null;
    }
  }

  String _fallbackRoleForUser(User user) {
    final employeeId = _employeeIdFromEmail(user);
    if (employeeId != null && employeeId.isNotEmpty) {
      return _roleFromEmployeeId(employeeId) ?? 'fse';
    }
    return 'fse';
  }

  /// Canonical office-suite role key (no spaces, lowercase). Security rules
  /// match the lowercase form, so always persist that — even when reading an
  /// older doc that happened to capture a PascalCase value.
  String _canonicalRole(String role) =>
      role.trim().toLowerCase().replaceAll(' ', '');

  List<List<String>> _officeRoleChunks() {
    final roles = kOfficeStaffRoles.toList(growable: false);
    final chunks = <List<String>>[];
    for (var i = 0; i < roles.length; i += _officeRoleChunkSize) {
      chunks.add(
        roles.sublist(i, (i + _officeRoleChunkSize).clamp(0, roles.length)),
      );
    }
    return chunks;
  }

  Future<QueryDocumentSnapshot<Map<String, dynamic>>?> _lookupOfficeUserByEmail(
    String email,
  ) async {
    for (final chunk in _officeRoleChunks()) {
      _logDirectoryLookup(
        'start',
        lookupType: 'email',
        email: email,
        roles: chunk,
      );
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .where('role', whereIn: chunk)
            .where('email', isEqualTo: email)
            .limit(1)
            .get();
        _logDirectoryLookup(
          snap.docs.isEmpty ? 'empty' : 'success',
          lookupType: 'email',
          email: email,
          roles: chunk,
          resultCount: snap.docs.length,
        );
        if (snap.docs.isNotEmpty) {
          return snap.docs.first;
        }
      } catch (error, stackTrace) {
        _logDirectoryLookup(
          'error',
          lookupType: 'email',
          email: email,
          roles: chunk,
          error: error,
          stackTrace: stackTrace,
        );
        rethrow;
      }
    }
    return null;
  }

  Future<QueryDocumentSnapshot<Map<String, dynamic>>?>
  _lookupOfficeUserByEmployeeId(String employeeId) async {
    for (final chunk in _officeRoleChunks()) {
      _logDirectoryLookup(
        'start',
        lookupType: 'employeeId',
        employeeId: employeeId,
        roles: chunk,
      );
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .where('role', whereIn: chunk)
            .where('employeeId', isEqualTo: employeeId)
            .limit(1)
            .get();
        _logDirectoryLookup(
          snap.docs.isEmpty ? 'empty' : 'success',
          lookupType: 'employeeId',
          employeeId: employeeId,
          roles: chunk,
          resultCount: snap.docs.length,
        );
        if (snap.docs.isNotEmpty) {
          return snap.docs.first;
        }
      } catch (error, stackTrace) {
        _logDirectoryLookup(
          'error',
          lookupType: 'employeeId',
          employeeId: employeeId,
          roles: chunk,
          error: error,
          stackTrace: stackTrace,
        );
        rethrow;
      }
    }
    return null;
  }

  Future<void> _ensureUserDoc({
    required User user,
    required String role,
    String? employeeId,
  }) async {
    final normalizedRole = _canonicalRole(role);
    final eId = (employeeId ?? _employeeIdFromEmail(user) ?? user.uid).trim();
    _logAuthFlow(
      'start',
      action: 'ensure_user_doc',
      user: user,
      role: normalizedRole,
      employeeId: eId,
    );
    final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final existingDoc = await docRef.get();
    final existingData = existingDoc.data() ?? <String, dynamic>{};
    final existingFullName =
        (existingData['fullName'] as String?)?.trim() ?? '';
    final existingName = (existingData['name'] as String?)?.trim() ?? '';
    final authDisplayName = user.displayName?.trim() ?? '';
    final resolvedName = [
      existingFullName,
      existingName,
      authDisplayName,
    ].firstWhere((v) => v.isNotEmpty, orElse: () => 'Employee');

    final mergedRoles = <String>[normalizedRole];
    for (final r in userRolesFromDoc(existingData)) {
      if (!mergedRoles.contains(r)) mergedRoles.add(r);
    }

    final payload = <String, dynamic>{
      'uid': user.uid,
      'role': normalizedRole,
      'roles': mergedRoles,
      'employeeId': eId,
      'email': user.email ?? '',
      'isActive': true,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (existingName.isEmpty) {
      payload['name'] = resolvedName;
    }
    if (existingFullName.isEmpty) {
      payload['fullName'] = resolvedName;
    }
    if (!existingDoc.exists) {
      payload['createdAt'] = FieldValue.serverTimestamp();
    }

    await docRef.set(payload, SetOptions(merge: true));
    _logAuthFlow(
      'success',
      action: 'ensure_user_doc',
      user: user,
      role: normalizedRole,
      employeeId: eId,
      fields: <String, Object?>{
        'existingDoc': existingDoc.exists,
        'mergedRoleCount': mergedRoles.length,
      },
    );
  }

  void _logRuntimeIdentity(User user, {String? resolvedRole}) {
    final app = Firebase.app();
    _logAuthFlow(
      'success',
      action: 'runtime_identity',
      user: user,
      email: user.email,
      role: resolvedRole,
      fields: <String, Object?>{
        'appName': app.name,
        'projectId': app.options.projectId,
        'appId': app.options.appId,
        'authDomain': app.options.authDomain,
        'isDefaultApp': app.name == defaultFirebaseAppName,
      },
    );
  }

  /// Resolves user role: first from users/{uid}, then fallback by email.
  Future<String?> _resolveRole(User user) async {
    try {
      _logAuthFlow(
        'start',
        action: 'resolve_role',
        user: user,
        email: user.email,
      );
      final uidDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final uidData = uidDoc.data() ?? <String, dynamic>{};
      final uidEmployeeId = (uidData['employeeId'] as String?)?.trim();
      final uidRole = (uidData['role'] as String? ?? '').trim();

      if (uidDoc.exists) {
        if (uidRole.isNotEmpty) {
          final canonical = _canonicalRole(uidRole);
          _logRuntimeIdentity(user, resolvedRole: canonical);
          _logAuthFlow(
            'success',
            action: 'resolve_role_from_uid_doc',
            user: user,
            role: canonical,
            employeeId: uidEmployeeId,
          );
          await _ensureUserDoc(
            user: user,
            role: canonical,
            employeeId: uidEmployeeId,
          );
          return canonical;
        }
        // Recover role if doc exists but role is missing.
        if (uidEmployeeId != null && uidEmployeeId.isNotEmpty) {
          final inferred = _roleFromEmployeeId(uidEmployeeId) ?? 'fse';
          _logRuntimeIdentity(user, resolvedRole: inferred);
          _logAuthFlow(
            'success',
            action: 'resolve_role_from_uid_employee_id',
            user: user,
            role: inferred,
            employeeId: uidEmployeeId,
          );
          await _ensureUserDoc(
            user: user,
            role: inferred,
            employeeId: uidEmployeeId,
          );
          return inferred;
        }
      }

      final email = user.email?.trim().toLowerCase();
      if (email != null && email.isNotEmpty) {
        final emailDoc = await _lookupOfficeUserByEmail(email);

        if (emailDoc != null) {
          final data = emailDoc.data();
          final role = (data['role'] as String? ?? '').trim();
          if (role.isNotEmpty) {
            final eId = (data['employeeId'] as String?)?.trim();
            _logRuntimeIdentity(user, resolvedRole: role);
            _logAuthFlow(
              'success',
              action: 'resolve_role_from_email_lookup',
              user: user,
              email: email,
              role: role,
              employeeId: eId,
            );
            await _ensureUserDoc(user: user, role: role, employeeId: eId);
            return role;
          }
        }
      }

      // Fallback for employeeId@crm.pk users
      final employeeId = _employeeIdFromEmail(user);
      if (employeeId != null && employeeId.isNotEmpty) {
        // Try employeeId lookup with common casing variants.
        final variants = <String>{
          employeeId,
          employeeId.toLowerCase(),
          employeeId.toUpperCase(),
        };
        for (final v in variants) {
          final employeeDoc = await _lookupOfficeUserByEmployeeId(v);
          if (employeeDoc != null) {
            final data = employeeDoc.data();
            final role = (data['role'] as String? ?? '').trim();
            if (role.isNotEmpty) {
              final eId = (data['employeeId'] as String?)?.trim() ?? employeeId;
              _logRuntimeIdentity(user, resolvedRole: role);
              _logAuthFlow(
                'success',
                action: 'resolve_role_from_employee_id_lookup',
                user: user,
                role: role,
                employeeId: eId,
              );
              await _ensureUserDoc(user: user, role: role, employeeId: eId);
              return role;
            }
          }
        }

        // Final fallback: infer role from employeeId prefix.
        final inferred = _roleFromEmployeeId(employeeId) ?? 'fse';
        _logRuntimeIdentity(user, resolvedRole: inferred);
        _logAuthFlow(
          'fallback',
          action: 'resolve_role_from_email_derived_employee_id',
          user: user,
          role: inferred,
          employeeId: employeeId,
        );
        await _ensureUserDoc(
          user: user,
          role: inferred,
          employeeId: employeeId,
        );
        return inferred;
      }

      // Final fallback for users with non-employeeId email formats.
      if (uidDoc.exists) {
        final fallbackRole = 'fse';
        _logRuntimeIdentity(user, resolvedRole: fallbackRole);
        _logAuthFlow(
          'fallback',
          action: 'resolve_role_uid_doc_default',
          user: user,
          role: fallbackRole,
        );
        await _ensureUserDoc(
          user: user,
          role: fallbackRole,
          employeeId: uidEmployeeId ?? user.uid,
        );
        return fallbackRole;
      }
    } catch (error, stackTrace) {
      final fallbackRole = _fallbackRoleForUser(user);
      final fallbackEmployeeId = _employeeIdFromEmail(user) ?? user.uid;
      _logRuntimeIdentity(user, resolvedRole: fallbackRole);
      _logAuthFlow(
        'error',
        action: 'resolve_role',
        user: user,
        role: fallbackRole,
        employeeId: fallbackEmployeeId,
        error: error,
        stackTrace: stackTrace,
      );
      try {
        await _ensureUserDoc(
          user: user,
          role: fallbackRole,
          employeeId: fallbackEmployeeId,
        );
      } catch (_) {}
      return fallbackRole;
    }

    final fallbackRole = _fallbackRoleForUser(user);
    final fallbackEmployeeId = _employeeIdFromEmail(user) ?? user.uid;
    _logRuntimeIdentity(user, resolvedRole: fallbackRole);
    _logAuthFlow(
      'fallback',
      action: 'resolve_role_default',
      user: user,
      role: fallbackRole,
      employeeId: fallbackEmployeeId,
    );
    try {
      await _ensureUserDoc(
        user: user,
        role: fallbackRole,
        employeeId: fallbackEmployeeId,
      );
    } catch (_) {}
    return fallbackRole;
  }

  Widget _dashboardForRole(String role) {
    switch (role.trim().toLowerCase()) {
      case 'superadmin':
        return const SuperAdminDashboard();
      case 'cto':
        return const CTODashboard();
      case 'admin':
      case 'operationsmanager':
        return const OperationsManagerDashboard();
      case 'mag':
      case 'magmanager':
        return const MAGDashboard();
      case 'salesmanager':
        return const SalesManagerDashboard();
      case 'fse':
        return const FSEDashboard();
      case 'qc':
        return const QCDashboard();
      case 'vettingofficer':
        return const VettingOfficerDashboard();
      case 'cx':
        return const CXDashboard();
      case 'hr':
        return const HRDashboard();
      case 'financeaccounts':
        return const FinanceAccountsDashboard();
      case 'technologydevelopment':
        return const TechnologyDevelopmentDashboard();
      default:
        return const LoginScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, authSnap) {
        final synced = authSnap.data ?? FirebaseAuth.instance.currentUser;

        // Only wait when auth is unresolved and no cached user hint.
        if (authSnap.connectionState == ConnectionState.waiting &&
            synced == null) {
          return const _LoadingScreen();
        }

        final user = synced;
        if (user == null) {
          return const LoginScreen();
        }

        return FutureBuilder<String?>(
          future: _resolveRole(user),
          builder: (context, roleSnap) {
            if (roleSnap.connectionState == ConnectionState.waiting) {
              return const _LoadingScreen();
            }

            final role = roleSnap.data?.trim() ?? '';

            if (role.isEmpty) {
              return _ProfileNotFoundScreen(
                onSignOut: () async {
                  await FirebaseAuth.instance.signOut();
                },
              );
            }

            return _dashboardForRole(role);
          },
        );
      },
    );
  }
}

class _ProfileNotFoundScreen extends StatelessWidget {
  const _ProfileNotFoundScreen({required this.onSignOut});
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.person_off_outlined,
                  color: AppColors.error,
                  size: 32,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Profile not found',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Your account could not be loaded. Contact your administrator to ensure your profile exists in the system.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.textHint),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: () async {
                  await onSignOut();
                },
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Sign out'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Center(child: AppLogo(size: 34)),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
