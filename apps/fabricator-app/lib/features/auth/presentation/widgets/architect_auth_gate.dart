import 'package:app/core/router/app_router.dart';
import 'dart:async';
import 'package:app/core/di/injector.dart';
import 'package:app/features/auth/domain/entities/auth_session_user.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/presentation/widgets/professional_access_coordinator.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

String? resolveArchitectGateRole({
  required String? localRole,
  required String? firebaseRole,
  required bool allowGuest,
}) {
  final normalizedLocal = localRole?.trim().toLowerCase();
  final normalizedFirebase = firebaseRole?.trim().toLowerCase();
  if (allowGuest && normalizedLocal == 'architect') return normalizedLocal;
  return normalizedFirebase == null || normalizedFirebase.isEmpty
      ? normalizedLocal
      : normalizedFirebase;
}

enum ArchitectProtectedAccess {
  verificationRequired,
  pending,
  rejected,
  approved,
}

ArchitectProtectedAccess resolveArchitectProtectedAccess(String? status) {
  return switch (status?.trim().toLowerCase()) {
    'approved' || 'active' || 'verified' => ArchitectProtectedAccess.approved,
    'pending' ||
    'verification_pending' ||
    'pending_approval' => ArchitectProtectedAccess.pending,
    'rejected' ||
    'verification_rejected' ||
    'declined' => ArchitectProtectedAccess.rejected,
    _ => ArchitectProtectedAccess.verificationRequired,
  };
}

bool isArchitectViewOnlyDestination(int index) => index == 3 || index == 10;

class DesignerAccessCoordinator {
  DesignerAccessCoordinator._();

  static Future<bool> require(
    BuildContext context, {
    required ProfessionalAccessPolicy policy,
    String title = 'Log in to continue',
    String message =
        'Enter your phone number to continue with your Designer account.',
  }) async {
    return ProfessionalAccessCoordinator.require(
      context,
      role: ProfessionalRole.designer,
      policy: policy,
      title: title,
      message: message,
    );
  }
}

class ArchitectAuthGate extends StatelessWidget {
  const ArchitectAuthGate({
    required this.child,
    this.allowRoleUpgrade = false,
    this.allowGuest = false,
    this.fallbackRouteName = AppRouter.architectWorkspace,
    super.key,
  });

  final Widget child;
  final bool allowRoleUpgrade;
  final bool allowGuest;
  final String fallbackRouteName;

  static const signInRouteName = AppRouter.architectSignIn;

  static Future<bool> requireAuth(
    BuildContext context, {
    String title = 'Log in to continue',
    String message =
        'Enter your phone number to continue with your Designer account.',
  }) {
    return DesignerAccessCoordinator.require(
      context,
      policy: ProfessionalAccessPolicy.authenticatedOnly,
      title: title,
      message: message,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (allowGuest) return child;
    return DesignerProtectedRouteGate(
      policy: ProfessionalAccessPolicy.authenticatedOnly,
      fallbackRouteName: fallbackRouteName,
      child: child,
    );
  }
}

class DesignerProtectedRouteGate extends StatefulWidget {
  const DesignerProtectedRouteGate({
    required this.child,
    required this.policy,
    this.fallbackRouteName = AppRouter.architectWorkspace,
    this.title = 'Log in to continue',
    this.message =
        'Enter your phone number to continue with your Designer account.',
    super.key,
  });

  final Widget child;
  final ProfessionalAccessPolicy policy;
  final String fallbackRouteName;
  final String title;
  final String message;

  @override
  State<DesignerProtectedRouteGate> createState() =>
      _DesignerProtectedRouteGateState();
}

class _DesignerProtectedRouteGateState
    extends State<DesignerProtectedRouteGate> {
  bool _started = false;
  bool _granted = false;
  StreamSubscription<AuthSessionUser?>? _sessionSubscription;
  int _sessionGeneration = 0;

  @override
  void initState() {
    super.initState();
    final repository = getIt<AuthSessionRepository>();
    var owner = repository.currentUser?.uid;
    _sessionSubscription = repository.authStateChanges.listen((user) {
      if (owner == user?.uid) return;
      owner = user?.uid;
      _sessionGeneration++;
      if (!mounted) return;
      setState(() => _granted = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.goNamed(widget.fallbackRouteName);
      });
    });
  }

  @override
  void dispose() {
    _sessionSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final sessionGeneration = _sessionGeneration;
      final guardedLocation = GoRouterState.of(context).matchedLocation;
      final granted = await DesignerAccessCoordinator.require(
        context,
        policy: widget.policy,
        title: widget.title,
        message: widget.message,
      );
      if (!mounted) return;
      if (sessionGeneration != _sessionGeneration) return;
      if (granted) {
        setState(() => _granted = true);
      } else if (GoRouterState.of(context).matchedLocation == guardedLocation) {
        context.goNamed(widget.fallbackRouteName);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_granted) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return widget.child;
  }
}
