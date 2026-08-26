import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/usecases/fabricator_auth_session_usecase.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_intent.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_approval_pending_sheet.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_approval_rejected_sheet.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_guest_phone_auth_sheet.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_verification_required_sheet.dart';
import 'package:app/core/di/injector.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class FabricatorAuthGate {
  FabricatorAuthGate._();

  static FabricatorAuthSessionUseCase get _session =>
      getIt<FabricatorAuthSessionUseCase>();

  static bool get isAuthenticated => _session.isAuthenticated;

  static Future<FabricatorAuthAccessState> currentAccessState() {
    return _session.currentAccessState();
  }

  static Future<FabricatorAuthRequirementResult> requireAuth(
    BuildContext context, {
    FabricatorAuthIntent? intent,
    String title = 'Log in to continue',
    String message =
        'Enter your phone number to continue with your fabricator account.',
    bool resumeInline = false,
    bool allowVerificationRequired = false,
    bool allowApprovalPending = false,
    bool allowApprovalRejected = false,
  }) async {
    await _prepareFabricatorAuth();
    if (intent != null) {
      await LocalStorageService.instance.savePendingFabricatorAuthIntent(
        intent,
      );
    }
    final accessState = await currentAccessState();
    switch (accessState) {
      case FabricatorAuthAccessState.approved:
        return FabricatorAuthRequirementResult.granted;
      case FabricatorAuthAccessState.verificationRequired:
        if (allowVerificationRequired) {
          return FabricatorAuthRequirementResult.granted;
        }
        if (!context.mounted) {
          return FabricatorAuthRequirementResult.blocked;
        }
        await FabricatorVerificationRequiredSheet.show(context);
        return FabricatorAuthRequirementResult.blocked;
      case FabricatorAuthAccessState.approvalPending:
        if (allowApprovalPending) {
          return FabricatorAuthRequirementResult.granted;
        }
        if (!context.mounted) {
          return FabricatorAuthRequirementResult.blocked;
        }
        await FabricatorApprovalPendingSheet.show(context);
        return FabricatorAuthRequirementResult.blocked;
      case FabricatorAuthAccessState.approvalRejected:
        if (allowApprovalRejected) {
          return FabricatorAuthRequirementResult.granted;
        }
        if (!context.mounted) {
          return FabricatorAuthRequirementResult.blocked;
        }
        await FabricatorApprovalRejectedSheet.show(context);
        return FabricatorAuthRequirementResult.blocked;
      case FabricatorAuthAccessState.guest:
      case FabricatorAuthAccessState.pendingOtp:
        break;
    }

    if (!context.mounted) {
      return FabricatorAuthRequirementResult.dismissed;
    }
    final result = await FabricatorGuestPhoneAuthSheet.show(
      context,
      hostContext: context,
      title: title,
      message: message,
      resumeInline: resumeInline,
    );
    if (!context.mounted || result != true) {
      if (intent != null) {
        await LocalStorageService.instance.clearPendingFabricatorAuthIntent();
      }
      return FabricatorAuthRequirementResult.dismissed;
    }
    return resumeInline
        ? FabricatorAuthRequirementResult.granted
        : FabricatorAuthRequirementResult.launchedAuth;
  }

  static Future<void> _prepareFabricatorAuth() async {
    await LocalStorageService.instance.setSelectedAuthRole('fabricator');
    final loadDraft = getIt<LoadAuthSignUpDraftUseCase>();
    final saveDraft = getIt<SaveAuthSignUpDraftUseCase>();
    final draft = loadDraft();
    if (draft.role != AuthUserRole.fabricator) {
      await saveDraft(draft.copyWith(role: AuthUserRole.fabricator));
    }
  }

  static Future<void> completeAuthAndResume(
    BuildContext context, {
    String defaultRoute = AppRouter.fabricatorInterface,
  }) async {
    final accessState = await currentAccessState();
    final intent = LocalStorageService.instance
        .getPendingFabricatorAuthIntent();
    if (!context.mounted) return;

    if (accessState == FabricatorAuthAccessState.approvalPending) {
      context.goNamed(
        defaultRoute,
        extra: const <String, dynamic>{'showApprovalPendingSheet': true},
      );
      return;
    }
    if (accessState == FabricatorAuthAccessState.approvalRejected) {
      context.goNamed(
        defaultRoute,
        extra: const <String, dynamic>{'showApprovalRejectedSheet': true},
      );
      return;
    }
    if (accessState == FabricatorAuthAccessState.verificationRequired) {
      context.goNamed(
        defaultRoute,
        extra: const <String, dynamic>{'showVerificationRequiredSheet': true},
      );
      return;
    }

    await LocalStorageService.instance.clearPendingFabricatorAuthIntent();
    if (!context.mounted) return;

    if (intent == null || intent.routeName.isEmpty) {
      context.goNamed(defaultRoute);
      return;
    }

    context.goNamed(intent.routeName, extra: intent.routeArguments);
  }
}
