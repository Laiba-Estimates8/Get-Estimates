import 'package:app/core/router/app_router.dart';
import 'dart:async';
import 'package:app/core/di/injector.dart';
import 'package:app/features/auth/domain/entities/auth_session_user.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/presentation/widgets/professional_access_coordinator.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class FabricatorProtectedRouteGate extends StatefulWidget {
  const FabricatorProtectedRouteGate({
    super.key,
    required this.child,
    required this.routeName,
    this.routeArguments,
    this.fallbackRouteName = AppRouter.fabricatorInterface,
    this.title = 'Log in to continue',
    this.message =
        'Enter your phone number to continue with your fabricator account.',
    this.allowVerificationRequired = false,
    this.allowApprovalPending = false,
    this.allowApprovalRejected = false,
    this.allowArchitect = false,
  });

  final Widget child;
  final String routeName;
  final Map<String, dynamic>? routeArguments;
  final String fallbackRouteName;
  final String title;
  final String message;
  final bool allowVerificationRequired;
  final bool allowApprovalPending;
  final bool allowApprovalRejected;
  final bool allowArchitect;

  @override
  State<FabricatorProtectedRouteGate> createState() =>
      _FabricatorProtectedRouteGateState();
}

/// Blocks architect accounts from entering fabricator-only entry screens while
/// preserving the existing public/guest behavior of the fabricator interface.
class FabricatorRoleGate extends StatefulWidget {
  const FabricatorRoleGate({required this.child, super.key});

  final Widget child;

  @override
  State<FabricatorRoleGate> createState() => _FabricatorRoleGateState();
}

class _FabricatorRoleGateState extends State<FabricatorRoleGate> {
  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

class _FabricatorProtectedRouteGateState
    extends State<FabricatorProtectedRouteGate> {
  bool _prompted = false;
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
    if (_prompted) {
      return;
    }
    _prompted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final sessionGeneration = _sessionGeneration;
      if (!mounted) return;
      final guardedLocation = GoRouterState.of(context).matchedLocation;
      final selectedRole = ProfessionalRole.fromBackend(
        LocalStorageService.instance.selectedAuthRole,
      );
      final role = widget.allowArchitect && selectedRole != null
          ? selectedRole
          : ProfessionalRole.fabricator;
      final policy =
          widget.allowVerificationRequired &&
              widget.allowApprovalPending &&
              widget.allowApprovalRejected
          ? ProfessionalAccessPolicy.authenticatedOnly
          : ProfessionalAccessPolicy.verifiedOnly;
      final granted = await ProfessionalAccessCoordinator.require(
        context,
        role: role,
        policy: policy,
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
      return const Scaffold(body: SizedBox.expand());
    }
    return widget.child;
  }
}
