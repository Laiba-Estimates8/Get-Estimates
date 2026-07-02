import 'package:app/app/router/app_router.dart';
import 'package:app/core/auth/homeowner_auth_access.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/data/repositories/authentication_repository.dart';
import 'package:app/features/auth/presentation/widgets/homeowner_guest_phone_auth_sheet.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HomeownerAuthGate {
  HomeownerAuthGate._();

  static AuthenticationRepository get _auth =>
      AuthenticationRepository.instance;

  static bool get isAuthenticated => _auth.currentUser != null;

  static HomeownerAuthAccessState currentAccessState({
    PendingPhoneAuthSession? pendingPhoneAuth,
    User? currentUser,
  }) {
    final resolvedUser = currentUser ?? _auth.currentUser;
    if (resolvedUser != null) {
      return HomeownerAuthAccessState.authenticated;
    }
    final resolvedPending =
        pendingPhoneAuth ?? LocalStorageService.instance.getPendingPhoneAuth();
    if (resolvedPending != null) {
      return HomeownerAuthAccessState.pendingOtp;
    }
    return HomeownerAuthAccessState.guest;
  }

  static Future<HomeownerAuthRequirementResult> requireAuth(
    BuildContext context, {
    required HomeownerAuthIntent intent,
    String title = 'Log in to continue',
    String message = 'Enter your phone number to continue with OTP.',
  }) async {
    if (isAuthenticated) return HomeownerAuthRequirementResult.granted;
    await LocalStorageService.instance.savePendingHomeownerAuthIntent(intent);
    if (!context.mounted) return HomeownerAuthRequirementResult.dismissed;
    final result = await showModalBottomSheet<bool>(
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
    if (result != true) {
      return HomeownerAuthRequirementResult.dismissed;
    }
    return HomeownerAuthRequirementResult.launchedAuth;
  }

  static Future<void> goToGuestHome(BuildContext context) async {
    await LocalStorageService.instance.setIsLoggedIn(false);
    await LocalStorageService.instance.clearPendingHomeownerAuthIntent();
    if (!context.mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRouter.homeOwnerInterface, (route) => false);
  }

  static Future<void> completeAuthAndResume(
    BuildContext context, {
    String defaultRoute = AppRouter.homeOwnerInterface,
  }) async {
    final intent = LocalStorageService.instance.getPendingHomeownerAuthIntent();
    await LocalStorageService.instance.clearPendingHomeownerAuthIntent();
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
