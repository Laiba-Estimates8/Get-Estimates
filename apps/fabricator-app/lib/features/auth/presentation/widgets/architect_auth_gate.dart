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
    this.allowGuest = false,
    this.fallbackRouteName = AppRouter.architectWorkspace,
    super.key,
  });

  final Widget child;
  final bool allowRoleUpgrade;
  final bool allowGuest;
  final String fallbackRouteName;

  /// Returning Architect users must enter the existing-account sign-in flow.
  /// The role chooser's welcome page is reserved for first-time onboarding.
  static const signInRouteName = AppRouter.architectSignIn;

  static Future<bool> requireAuth(
    BuildContext context, {
    String title = 'Log in to continue',
    String message =
        'Enter your phone number to continue with your Architect account.',
  }) async {
    if (FirebaseAuth.instance.currentUser != null) return true;
    if (!context.mounted) return false;

    final shouldLogin = await _showArchitectLoginSheet(
      context,
      title: title,
      message: message,
    );
    if (!context.mounted || shouldLogin != true) return false;
    await LocalStorageService.instance.setSelectedAuthRole('architect');
    if (context.mounted) context.goNamed(signInRouteName);
    return false;
  }

  @override
  State<ArchitectAuthGate> createState() => _ArchitectAuthGateState();
}

class _ArchitectAuthGateState extends State<ArchitectAuthGate> {
  bool _redirectScheduled = false;
  bool _loginPromptScheduled = false;

  void _redirectToRoleSelection() {
    if (_redirectScheduled) return;
    _redirectScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.goNamed(AppRouter.roleSelection);
    });
  }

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
          final selectedRole = LocalStorageService.instance.selectedAuthRole
              ?.trim()
              .toLowerCase();
          if (selectedRole == 'architect' && widget.allowGuest) {
            return widget.child;
          }
          if (selectedRole == 'architect') {
            _showLoginPrompt();
            return const Scaffold(body: SizedBox.expand());
          }
          _redirectToRoleSelection();
          return const Scaffold(body: SizedBox.expand());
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
            final localRole = LocalStorageService.instance.selectedAuthRole
                ?.trim()
                .toLowerCase();
            final role = userSnapshot.data
                ?.data()?['role']
                ?.toString()
                .trim()
                .toLowerCase();
            final resolvedRole = role == null || role.isEmpty
                ? localRole
                : role;
            if (resolvedRole != 'architect' && !widget.allowRoleUpgrade) {
              _redirectToRoleSelection();
              return const Scaffold(body: SizedBox.expand());
            }
            return widget.child;
          },
        );
      },
    );
  }

  void _showLoginPrompt() {
    if (_loginPromptScheduled) return;
    _loginPromptScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final shouldLogin = await _showArchitectLoginSheet(
        context,
        title: 'Log in to continue',
        message: 'Sign in to open your Architect workspace and profile.',
      );
      if (!mounted) return;
      if (shouldLogin != true) {
        context.goNamed(widget.fallbackRouteName);
        return;
      }
      await LocalStorageService.instance.setSelectedAuthRole('architect');
      if (mounted) context.goNamed(ArchitectAuthGate.signInRouteName);
    });
  }
}

Future<bool?> _showArchitectLoginSheet(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: const BoxDecoration(
                  color: Color(0xFFDCE7EE),
                  borderRadius: BorderRadius.all(Radius.circular(99)),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(color: Color(0xFF5F7380), height: 1.35),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.of(sheetContext).pop(true),
              child: const Text('Log in'),
            ),
          ],
        ),
      ),
    ),
  );
}
