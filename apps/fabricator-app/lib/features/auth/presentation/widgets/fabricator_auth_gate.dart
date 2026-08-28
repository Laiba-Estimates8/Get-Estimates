import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/usecases/fabricator_auth_session_usecase.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_intent.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/presentation/widgets/professional_access_coordinator.dart';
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
    final policy =
        allowVerificationRequired &&
            allowApprovalPending &&
            allowApprovalRejected
        ? ProfessionalAccessPolicy.authenticatedOnly
        : ProfessionalAccessPolicy.verifiedOnly;
    final granted = await ProfessionalAccessCoordinator.require(
      context,
      role: ProfessionalRole.fabricator,
      policy: policy,
      title: title,
      message: message,
    );
    return granted
        ? FabricatorAuthRequirementResult.granted
        : FabricatorAuthRequirementResult.blocked;
  }

  static Future<void> completeAuthAndResume(
    BuildContext context, {
    String defaultRoute = AppRouter.fabricatorInterface,
  }) async {
    final intent = LocalStorageService.instance
        .getPendingFabricatorAuthIntent();
    if (!context.mounted) return;

    await LocalStorageService.instance.clearPendingFabricatorAuthIntent();
    if (!context.mounted) return;

    if (intent == null || intent.routeName.isEmpty) {
      context.goNamed(defaultRoute);
      return;
    }

    context.goNamed(intent.routeName, extra: intent.routeArguments);
  }
}
