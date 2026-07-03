import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/usecases/fabricator_auth_session_usecase.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_intent.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_guest_phone_auth_sheet.dart';
import 'package:app/core/di/injector.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class FabricatorAuthGate {
  FabricatorAuthGate._();

  static FabricatorAuthSessionUseCase get _session =>
      getIt<FabricatorAuthSessionUseCase>();

  static bool get isAuthenticated => _session.isAuthenticated;

  static Future<FabricatorAuthRequirementResult> requireAuth(
    BuildContext context, {
    FabricatorAuthIntent? intent,
    String title = 'Log in to continue',
    String message =
        'Enter your phone number to continue with your fabricator account.',
    bool resumeInline = false,
  }) async {
    if (isAuthenticated) {
      return FabricatorAuthRequirementResult.granted;
    }
    if (intent != null) {
      await LocalStorageService.instance.savePendingFabricatorAuthIntent(intent);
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

  static Future<void> completeAuthAndResume(
    BuildContext context, {
    String defaultRoute = AppRouter.fabricatorInterface,
  }) async {
    final intent = LocalStorageService.instance.getPendingFabricatorAuthIntent();
    await LocalStorageService.instance.clearPendingFabricatorAuthIntent();
    if (!context.mounted) return;

    if (intent == null || intent.routeName.isEmpty) {
      context.goNamed(defaultRoute);
      return;
    }

    context.goNamed(intent.routeName, extra: intent.routeArguments);
  }
}
