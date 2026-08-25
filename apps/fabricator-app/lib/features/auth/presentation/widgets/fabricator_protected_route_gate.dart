import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_intent.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_auth_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
  bool _checked = false;
  bool _architectAccount = false;

  @override
  void initState() {
    super.initState();
    _checkRole();
  }

  Future<void> _checkRole() async {
    var architect =
        LocalStorageService.instance.selectedAuthRole == 'architect';
    final user = FirebaseAuth.instance.currentUser;
    if (!architect && user != null) {
      try {
        final data =
            (await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .get())
                .data();
        architect = data?['role']?.toString().trim() == 'architect';
      } catch (_) {
        // Keep the local role decision when Firestore is temporarily offline.
      }
    }
    if (!mounted) return;
    setState(() {
      _checked = true;
      _architectAccount = architect;
    });
    if (architect) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.goNamed(AppRouter.roleSelection);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked || _architectAccount) {
      return const Scaffold(body: SizedBox.expand());
    }
    return widget.child;
  }
}

class _FabricatorProtectedRouteGateState
    extends State<FabricatorProtectedRouteGate> {
  bool _prompted = false;
  bool _granted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prompted) {
      return;
    }
    _prompted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      var isArchitect =
          LocalStorageService.instance.selectedAuthRole == 'architect';
      if (!isArchitect) {
        isArchitect = await _isArchitectAccount();
      }
      if (!mounted) return;
      if (isArchitect && !widget.allowArchitect) {
        context.goNamed(AppRouter.roleSelection);
        return;
      }
      if (isArchitect && widget.allowArchitect) {
        setState(() => _granted = true);
        return;
      }
      final result = await FabricatorAuthGate.requireAuth(
        context,
        intent: FabricatorAuthIntent(
          routeName: widget.routeName,
          routeArguments: widget.routeArguments,
          fallbackRouteName: widget.fallbackRouteName,
          message: widget.message,
        ),
        title: widget.title,
        message: widget.message,
        allowVerificationRequired: widget.allowVerificationRequired,
        allowApprovalPending: widget.allowApprovalPending,
        allowApprovalRejected: widget.allowApprovalRejected,
      );
      if (!mounted ||
          result == FabricatorAuthRequirementResult.granted ||
          result == FabricatorAuthRequirementResult.launchedAuth) {
        if (mounted && result == FabricatorAuthRequirementResult.granted) {
          setState(() => _granted = true);
        }
        return;
      }
      context.goNamed(widget.fallbackRouteName);
    });
  }

  Future<bool> _isArchitectAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    try {
      final data =
          (await FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .get())
              .data();
      return data?['role']?.toString().trim() == 'architect';
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_granted) {
      return const Scaffold(body: SizedBox.expand());
    }
    return widget.child;
  }
}
