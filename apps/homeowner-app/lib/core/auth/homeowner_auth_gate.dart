import 'package:app/app/router/app_router.dart';
import 'package:app/core/auth/homeowner_auth_access.dart';
import 'package:app/core/auth/sign_up_flow.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/data/repositories/authentication_repository.dart';
import 'package:app/presentation/widgets/homeowner_auth_required_dialog.dart';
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
    String title = 'Sign up or log in',
    String message =
        'Create an account or log in with OTP to continue this action.',
  }) async {
    if (isAuthenticated) return HomeownerAuthRequirementResult.granted;
    await LocalStorageService.instance.savePendingHomeownerAuthIntent(intent);
    if (!context.mounted) return HomeownerAuthRequirementResult.dismissed;
    final action = await showDialog<HomeownerAuthDialogAction>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) =>
          HomeownerAuthRequiredDialog(title: title, message: message),
    );
    if (!context.mounted) return HomeownerAuthRequirementResult.dismissed;
    if (action == null) {
      return HomeownerAuthRequirementResult.dismissed;
    }

    final navigator = Navigator.of(context);
    switch (action) {
      case HomeownerAuthDialogAction.signup:
        SignUpFlow.instance.setRole(UserRole.homeOwner);
        navigator.pushReplacementNamed(
          AppRouter.loginSignupThreeSignUpForm,
          arguments: const {'flow': 'signup'},
        );
        return HomeownerAuthRequirementResult.launchedAuth;
      case HomeownerAuthDialogAction.signin:
        navigator.pushReplacementNamed(
          AppRouter.loginSignupSixSignIn,
          arguments: const {'flow': 'signin'},
        );
        return HomeownerAuthRequirementResult.launchedAuth;
    }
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
