import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

class ArchitectAuthGate extends StatefulWidget {
  const ArchitectAuthGate({
    required this.child,
    this.allowRoleUpgrade = false,
    super.key,
  });

  final Widget child;
  final bool allowRoleUpgrade;

  @override
  State<ArchitectAuthGate> createState() => _ArchitectAuthGateState();
}

class _ArchitectAuthGateState extends State<ArchitectAuthGate> {
  bool _redirectScheduled = false;

  void _redirectToRoleSelection() {
    if (_redirectScheduled) return;
    _redirectScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.goNamed(AppRouter.roleSelection);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (LocalStorageService.instance.selectedAuthRole != 'architect' &&
        !widget.allowRoleUpgrade) {
      _redirectToRoleSelection();
      return const Scaffold(body: SizedBox.expand());
    }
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
        return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(snapshot.data!.uid)
              .get(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            final role = userSnapshot.data?.data()?['role']?.toString().trim();
            if (role != null &&
                role.isNotEmpty &&
                role != 'architect' &&
                !widget.allowRoleUpgrade) {
              _redirectToRoleSelection();
              return const Scaffold(body: SizedBox.expand());
            }
            return widget.child;
          },
        );
      },
    );
  }
}
