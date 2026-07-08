import 'package:app/app/router/app_router.dart';
import 'package:app/shared/models/homeowner_auth_access.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/auth/presentation/widgets/homeowner_guest_phone_auth_sheet.dart';
import 'package:app/shared/widgets/app_success_feedback.dart';
import 'package:flutter/material.dart';

class HomeownerAuthGate {
  HomeownerAuthGate._();

  static HomeownerAuthSessionUseCase get _session =>
      HomeownerAuthSessionUseCase.instance;

  static bool get isAuthenticated => _session.isAuthenticated;

  static dynamic get authenticatedUser => _session.authenticatedUser;

  static Stream get authenticatedUserChanges =>
      _session.authenticatedUserChanges;

  static HomeownerAuthAccessState currentAccessState({
    dynamic pendingPhoneAuth,
    dynamic currentUser,
  }) => _session.currentAccessState(
    pendingPhoneAuth: pendingPhoneAuth,
    currentUser: currentUser,
  );

  static Future<HomeownerAuthRequirementResult> requireAuth(
    BuildContext context, {
    required HomeownerAuthIntent intent,
    String title = 'Log in to continue',
    String message = 'Enter your phone number to continue with OTP.',
  }) async {
    if (isAuthenticated) return HomeownerAuthRequirementResult.granted;
    await _session.savePendingHomeownerAuthIntent(intent);
    if (!context.mounted) return HomeownerAuthRequirementResult.dismissed;
    final result = await showModalBottomSheet<HomeownerGuestAuthSheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => HomeownerGuestPhoneAuthSheet(
        hostContext: context,
        title: title,
        message: message,
      ),
    );
    if (!context.mounted) return HomeownerAuthRequirementResult.dismissed;
    if (result?.authenticated != true) {
      return HomeownerAuthRequirementResult.dismissed;
    }
    final successMessage = result?.successMessage?.trim();
    if (successMessage?.isNotEmpty == true) {
      await AppSuccessFeedback.show(context, successMessage!);
      if (!context.mounted) return HomeownerAuthRequirementResult.dismissed;
    }
    await completeAuthAndResume(context);
    if (!context.mounted) return HomeownerAuthRequirementResult.dismissed;
    return HomeownerAuthRequirementResult.launchedAuth;
  }

  static Future<void> goToGuestHome(BuildContext context) async {
    await _session.clearResolverAuthenticated();
    await _session.clearPendingHomeownerAuthIntent();
    if (!context.mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRouter.homeOwnerInterface, (route) => false);
  }

  static Future<void> completeAuthAndResume(
    BuildContext context, {
    String defaultRoute = AppRouter.homeOwnerInterface,
  }) async {
    final intent = await _session.takePendingHomeownerAuthIntent();
    if (!context.mounted) return;

    if (intent == null || intent.routeName.isEmpty) {
      Navigator.of(context).pushNamedAndRemoveUntil(defaultRoute, (r) => false);
      return;
    }

    Navigator.of(context).pushNamedAndRemoveUntil(
      intent.routeName,
      (route) => false,
      arguments: intent.routeArguments,
    );
  }
}

enum HomeownerAuthRequirementResult { granted, launchedAuth, dismissed }
