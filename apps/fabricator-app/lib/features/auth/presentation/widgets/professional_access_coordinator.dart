import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/presentation/cubit/professional_access_cubit.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_approval_pending_sheet.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_approval_rejected_sheet.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_guest_phone_auth_sheet.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_verification_required_sheet.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ProfessionalAccessCoordinator {
  ProfessionalAccessCoordinator._();

  static bool _showingAccessFlow = false;

  static Future<bool> require(
    BuildContext context, {
    required ProfessionalRole role,
    required ProfessionalAccessPolicy policy,
    String? title,
    String? message,
  }) async {
    if (_showingAccessFlow) return false;
    _showingAccessFlow = true;
    final cubit = getIt<ProfessionalAccessCubit>();
    try {
      await _prepareRole(role);
      if (!context.mounted) return false;

      var resolution = await cubit.check(
        role: role,
        policy: policy,
        forceRefresh: true,
      );
      if (!context.mounted) return false;

      if (resolution.decision == ProfessionalAccessDecision.loginRequired) {
        final loggedIn = await FabricatorGuestPhoneAuthSheet.show(
          context,
          hostContext: context,
          title: title ?? 'Log in to continue',
          message:
              message ??
              'Enter your phone number to continue with your ${role.label} account.',
          resumeInline: true,
        );
        if (!context.mounted || loggedIn != true) return false;
        resolution = await cubit.check(
          role: role,
          policy: policy,
          forceRefresh: true,
        );
        if (!context.mounted) return false;
      }

      if (resolution.decision ==
          ProfessionalAccessDecision.profileCompletionRequired) {
        final completed = await FabricatorGuestPhoneAuthSheet.show(
          context,
          hostContext: context,
          title: 'Complete Profile',
          message:
              'Add your name and city before continuing with your ${role.label} account.',
          resumeInline: true,
          profileOnly: true,
          initialFullName: resolution.snapshot.fullName,
          initialCity: resolution.snapshot.city,
        );
        if (!context.mounted || completed != true) return false;
        resolution = await cubit.check(
          role: role,
          policy: policy,
          forceRefresh: true,
        );
        if (!context.mounted) return false;
      }

      return await _handleDecision(context, role: role, resolution: resolution);
    } finally {
      await cubit.close();
      _showingAccessFlow = false;
    }
  }

  static Future<bool> _handleDecision(
    BuildContext context, {
    required ProfessionalRole role,
    required ProfessionalAccessResolution resolution,
  }) async {
    switch (resolution.decision) {
      case ProfessionalAccessDecision.granted:
        return true;
      case ProfessionalAccessDecision.verificationRequired:
        await FabricatorVerificationRequiredSheet.show(
          context,
          roleLabel: role.label,
          verificationRouteName: role == ProfessionalRole.designer
              ? AppRouter.architectVerification
              : AppRouter.fabricatorVerification,
        );
        return false;
      case ProfessionalAccessDecision.approvalPending:
        await FabricatorApprovalPendingSheet.show(
          context,
          roleLabel: role.label,
        );
        return false;
      case ProfessionalAccessDecision.approvalRejected:
        await FabricatorApprovalRejectedSheet.show(
          context,
          roleLabel: role.label,
          verificationRouteName: role == ProfessionalRole.designer
              ? AppRouter.architectVerification
              : AppRouter.fabricatorVerification,
          allowResubmission: true,
        );
        return false;
      case ProfessionalAccessDecision.roleSelectionRequired:
        context.goNamed(AppRouter.roleSelection);
        return false;
      case ProfessionalAccessDecision.temporarilyUnavailable:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'We could not verify your account access. Check your connection and try again.',
            ),
            backgroundColor: Color(0xFFC23A3A),
          ),
        );
        return false;
      case ProfessionalAccessDecision.loginRequired:
      case ProfessionalAccessDecision.profileCompletionRequired:
        return false;
    }
  }

  static Future<void> _prepareRole(ProfessionalRole role) async {
    await LocalStorageService.instance.setSelectedAuthRole(role.backendKey);
    final loadDraft = getIt<LoadAuthSignUpDraftUseCase>();
    final saveDraft = getIt<SaveAuthSignUpDraftUseCase>();
    final expectedRole = role == ProfessionalRole.designer
        ? AuthUserRole.architect
        : AuthUserRole.fabricator;
    final draft = loadDraft();
    if (draft.role != expectedRole) {
      await saveDraft(draft.copyWith(role: expectedRole));
    }
  }
}
