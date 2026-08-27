import 'package:app/core/router/app_router.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_guest_phone_auth_sheet.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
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

    await _prepareArchitectAuth();
    if (!context.mounted) return false;
    final loggedIn = await FabricatorGuestPhoneAuthSheet.show(
      context,
      hostContext: context,
      title: title,
      message: message,
      resumeInline: true,
    );
    return context.mounted &&
        loggedIn == true &&
        FirebaseAuth.instance.currentUser != null;
  }

  static Future<void> _prepareArchitectAuth() async {
    await LocalStorageService.instance.setSelectedAuthRole('architect');
    final loadDraft = getIt<LoadAuthSignUpDraftUseCase>();
    final saveDraft = getIt<SaveAuthSignUpDraftUseCase>();
    final draft = loadDraft();
    if (draft.role != AuthUserRole.architect) {
      await saveDraft(draft.copyWith(role: AuthUserRole.architect));
    }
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
            final resolvedRole = resolveArchitectGateRole(
              localRole: localRole,
              firebaseRole: role,
              allowGuest: widget.allowGuest,
            );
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
      await ArchitectAuthGate._prepareArchitectAuth();
      if (!mounted) return;
      final loggedIn = await FabricatorGuestPhoneAuthSheet.show(
        context,
        hostContext: context,
        title: 'Log in to continue',
        message: 'Sign in to open your Architect workspace and profile.',
        resumeInline: true,
      );
      if (!mounted) return;
      if (loggedIn != true) {
        context.goNamed(widget.fallbackRouteName);
      }
    });
  }
}
