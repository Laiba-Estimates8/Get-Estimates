import 'package:app/core/router/app_router.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_intent.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_auth_gate.dart';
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

  @override
  State<FabricatorProtectedRouteGate> createState() =>
      _FabricatorProtectedRouteGateState();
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

  @override
  Widget build(BuildContext context) {
    if (!_granted) {
      return const Scaffold(body: SizedBox.expand());
    }
    return widget.child;
  }
}
