import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/presentation/cubit/designer_access_cubit.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_approval_pending_sheet.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_approval_rejected_sheet.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_guest_phone_auth_sheet.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_verification_required_sheet.dart';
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
    await _prepareDesignerAuth();
    if (!context.mounted) return false;

    final cubit = getIt<DesignerAccessCubit>();
    try {
      var completedProfileInThisFlow = false;
      var resolution = await cubit.check(policy, forceRefresh: true);
      if (!context.mounted) return false;
      if (resolution == null) {
        _showAccessError(context, cubit.state.errorMessage);
        return false;
      }

      if (resolution.decision == ProfessionalAccessDecision.loginRequired) {
        final loggedIn = await FabricatorGuestPhoneAuthSheet.show(
          context,
          hostContext: context,
          title: title,
          message: message,
          resumeInline: true,
        );
        if (!context.mounted || loggedIn != true) return false;
        resolution = await cubit.check(policy, forceRefresh: true);
        if (!context.mounted) return false;
        if (resolution == null) {
          _showAccessError(context, cubit.state.errorMessage);
          return false;
        }
      }

      if (resolution.decision ==
          ProfessionalAccessDecision.profileCompletionRequired) {
        final completed = await FabricatorGuestPhoneAuthSheet.show(
          context,
          hostContext: context,
          title: 'Complete Profile',
          message:
              'Add your name and city before continuing with your Designer account.',
          resumeInline: true,
          profileOnly: true,
          initialFullName: resolution.snapshot.fullName,
          initialCity: resolution.snapshot.city,
        );
        if (!context.mounted || completed != true) return false;
        completedProfileInThisFlow = true;
        resolution = await cubit.check(policy, forceRefresh: true);
        if (!context.mounted) return false;
        if (resolution == null) {
          _showAccessError(context, cubit.state.errorMessage);
          return false;
        }
      }

      if (completedProfileInThisFlow &&
          policy != ProfessionalAccessPolicy.verifiedOnly &&
          resolution.snapshot.verificationStatus !=
              ProfessionalVerificationStatus.approved) {
        final locationBeforeSheet = GoRouterState.of(context).matchedLocation;
        await _showVerificationFeedback(context, resolution.decision);
        if (!context.mounted ||
            GoRouterState.of(context).matchedLocation != locationBeforeSheet) {
          return false;
        }
        return true;
      }

      switch (resolution.decision) {
        case ProfessionalAccessDecision.granted:
          return true;
        case ProfessionalAccessDecision.verificationRequired:
          await FabricatorVerificationRequiredSheet.show(
            context,
            roleLabel: 'Designer',
            verificationRouteName: AppRouter.architectVerification,
          );
          return false;
        case ProfessionalAccessDecision.approvalPending:
          await FabricatorApprovalPendingSheet.show(
            context,
            roleLabel: 'Designer',
          );
          return false;
        case ProfessionalAccessDecision.approvalRejected:
          await FabricatorApprovalRejectedSheet.show(
            context,
            roleLabel: 'Designer',
            verificationRouteName: AppRouter.architectVerification,
            allowResubmission: true,
          );
          return false;
        case ProfessionalAccessDecision.roleSelectionRequired:
          context.goNamed(AppRouter.roleSelection);
          return false;
        case ProfessionalAccessDecision.loginRequired:
        case ProfessionalAccessDecision.profileCompletionRequired:
          return false;
      }
    } finally {
      await cubit.close();
    }
  }

  static Future<void> _showVerificationFeedback(
    BuildContext context,
    ProfessionalAccessDecision decision,
  ) async {
    switch (decision) {
      case ProfessionalAccessDecision.verificationRequired:
        await FabricatorVerificationRequiredSheet.show(
          context,
          roleLabel: 'Designer',
          verificationRouteName: AppRouter.architectVerification,
        );
        return;
      case ProfessionalAccessDecision.approvalPending:
        await FabricatorApprovalPendingSheet.show(
          context,
          roleLabel: 'Designer',
        );
        return;
      case ProfessionalAccessDecision.approvalRejected:
        await FabricatorApprovalRejectedSheet.show(
          context,
          roleLabel: 'Designer',
          verificationRouteName: AppRouter.architectVerification,
          allowResubmission: true,
        );
        return;
      case ProfessionalAccessDecision.granted:
      case ProfessionalAccessDecision.loginRequired:
      case ProfessionalAccessDecision.roleSelectionRequired:
      case ProfessionalAccessDecision.profileCompletionRequired:
        return;
    }
  }

  static Future<void> _prepareDesignerAuth() async {
    await LocalStorageService.instance.setSelectedAuthRole('architect');
    final loadDraft = getIt<LoadAuthSignUpDraftUseCase>();
    final saveDraft = getIt<SaveAuthSignUpDraftUseCase>();
    final draft = loadDraft();
    if (draft.role != AuthUserRole.architect) {
      await saveDraft(draft.copyWith(role: AuthUserRole.architect));
    }
  }

  static void _showAccessError(BuildContext context, String? message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message ?? 'Could not check your account access. Please try again.',
        ),
        backgroundColor: const Color(0xFFC23A3A),
      ),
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final guardedLocation = GoRouterState.of(context).matchedLocation;
      final granted = await DesignerAccessCoordinator.require(
        context,
        policy: widget.policy,
        title: widget.title,
        message: widget.message,
      );
      if (!mounted) return;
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
