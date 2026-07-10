import 'package:app/app/router/app_router.dart';
import 'package:app/app/router/homeowner_shell_route_names.dart';
import 'package:app/shared/models/homeowner_auth_access.dart';
import 'package:app/features/auth/presentation/navigation/homeowner_auth_gate.dart';
import 'package:flutter/material.dart';

class HomeownerProtectedRouteGate extends StatefulWidget {
  const HomeownerProtectedRouteGate({
    super.key,
    required this.child,
    required this.routeName,
    this.routeArguments,
    this.fallbackRouteName = HomeownerShellRouteNames.home,
    this.title = 'Log in to continue',
    this.message = 'Enter your phone number to continue with OTP.',
  });

  final Widget child;
  final String routeName;
  final Map<String, dynamic>? routeArguments;
  final String fallbackRouteName;
  final String title;
  final String message;

  @override
  State<HomeownerProtectedRouteGate> createState() =>
      _HomeownerProtectedRouteGateState();
}

class _HomeownerProtectedRouteGateState
    extends State<HomeownerProtectedRouteGate> {
  bool _prompted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prompted || HomeownerAuthGate.isAuthenticated) return;
    _prompted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final result = await HomeownerAuthGate.requireAuth(
        context,
        intent: HomeownerAuthIntent(
          routeName: widget.routeName,
          routeArguments: widget.routeArguments,
          fallbackRouteName: widget.fallbackRouteName,
          message: widget.message,
        ),
        title: widget.title,
        message: widget.message,
      );
      if (!mounted ||
          result == HomeownerAuthRequirementResult.granted ||
          result == HomeownerAuthRequirementResult.launchedAuth) {
        return;
      }
      AppRouter.go(context, widget.fallbackRouteName);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!HomeownerAuthGate.isAuthenticated) {
      return const Scaffold(body: SizedBox.expand());
    }
    return widget.child;
  }
}
