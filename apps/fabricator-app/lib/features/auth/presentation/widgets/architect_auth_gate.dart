import 'package:app/core/router/app_router.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

class ArchitectAuthGate extends StatelessWidget {
  const ArchitectAuthGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data == null) {
          return Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => context.goNamed(AppRouter.loginSignupOne),
                child: const Text('Log in to continue'),
              ),
            ),
          );
        }
        return child;
      },
    );
  }
}
