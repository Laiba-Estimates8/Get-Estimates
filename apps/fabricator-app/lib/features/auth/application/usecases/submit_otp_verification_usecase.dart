import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/support/phone_auth_error_messages.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/entities/phone_verification_completion.dart';
import 'package:app/features/auth/domain/usecases/clear_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/complete_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/create_phone_credential_usecase.dart';
import 'package:app/features/auth/domain/usecases/finalize_verified_otp_session_usecase.dart';
import 'package:app/features/auth/domain/usecases/resolve_post_auth_route_usecase.dart';
import 'package:app/features/auth/domain/usecases/set_auth_logged_in_usecase.dart';
import 'package:app/features/auth/domain/usecases/sign_in_with_custom_token_usecase.dart';
import 'package:app/features/auth/domain/usecases/verify_hybrid_otp_usecase.dart';
import 'package:app/features/auth/data/datasources/phone_signup_profile_sync.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class SubmitOtpVerificationUseCase {
  SubmitOtpVerificationUseCase(
    this._createPhoneCredential,
    this._completePhoneVerification,
    this._verifyHybridOtp,
    this._signInWithCustomToken,
    this._finalizeVerifiedOtpSession,
    this._clearPendingPhoneVerification,
    this._setAuthLoggedIn,
    this._resolvePostAuthRoute,
  );

  final CreatePhoneCredentialUseCase _createPhoneCredential;
  final CompletePhoneVerificationUseCase _completePhoneVerification;
  final VerifyHybridOtpUseCase _verifyHybridOtp;
  final SignInWithCustomTokenUseCase _signInWithCustomToken;
  final FinalizeVerifiedOtpSessionUseCase _finalizeVerifiedOtpSession;
  final ClearPendingPhoneVerificationUseCase _clearPendingPhoneVerification;
  final SetAuthLoggedInUseCase _setAuthLoggedIn;
  final ResolvePostAuthRouteUseCase _resolvePostAuthRoute;

  Future<Result<AuthNavigationResult>> call({
    required String verificationId,
    required String smsCode,
    required String phoneNumber,
    required String flow,
    required AuthSignUpDraft draft,
    String channel = 'phone',
    String? sessionId,
    String fullNameOverride = '',
    bool allowGuestProfileCompletion = false,
  }) async {
    try {
      final fullName = fullNameOverride.trim().isNotEmpty
          ? fullNameOverride.trim()
          : draft.fullName.trim();
      final completion = channel == 'whatsapp'
          ? await _completeWhatsappVerification(
              sessionId: sessionId,
              smsCode: smsCode,
              phoneNumber: phoneNumber,
              flow: flow,
              fullName: fullName,
              draft: draft,
              allowGuestProfileCompletion: allowGuestProfileCompletion,
            )
          : await _completePhoneVerification(
              credential: _createPhoneCredential(
                verificationId: verificationId,
                smsCode: smsCode,
              ),
              phoneNumber: phoneNumber,
              fullNameFromSignup: fullName.isEmpty ? null : fullName,
              cityFromSignup: draft.city.trim().isEmpty
                  ? null
                  : draft.city.trim(),
              signUpPassword: draft.password,
              linkCurrentUser:
                  draft.role == AuthUserRole.architect &&
                  FirebaseAuth.instance.currentUser?.isAnonymous == true,
              fallbackToSignInIfCurrentUserMissing: true,
            );
      await _clearPendingPhoneVerification();
      await _setAuthLoggedIn(true);
      if (allowGuestProfileCompletion && !completion.hadExistingAccount) {
        return Success(
          AuthNavigationResult(
            routeName: _profileCompletionRoute(draft),
            requiresGuestProfileCompletion: true,
            arguments: <String, dynamic>{
              'phoneNumber': phoneNumber,
              if (fullName.isNotEmpty) 'fullName': fullName,
              if (draft.city.trim().isNotEmpty) 'city': draft.city.trim(),
            },
          ),
        );
      }
      final route = await _resolvePostAuthRoute();
      return Success(AuthNavigationResult(routeName: route));
    } on FirebaseAuthException catch (error) {
      return ResultFailure<AuthNavigationResult>(
        AuthFailure(friendlyPhoneOtpSubmitMessage(error)),
      );
    } catch (error) {
      // Keep the user-facing message useful when a post-auth Firestore sync
      // or account finalization fails outside FirebaseAuthException. The old
      // generic text made Architect failures impossible to diagnose.
      final detail = error.toString().replaceFirst('Exception: ', '').trim();
      if (kDebugMode && detail.isNotEmpty) {
        final roleLabel = draft.role == AuthUserRole.architect
            ? 'Architect'
            : 'Fabricator';
        return ResultFailure<AuthNavigationResult>(
          AuthFailure('$roleLabel verification failed: $detail'),
        );
      }
      return const ResultFailure<AuthNavigationResult>(
        AuthFailure(
          'Your phone was verified, but your profile could not be saved. Please try again.',
        ),
      );
    }
  }

  String _profileCompletionRoute(AuthSignUpDraft draft) {
    return draft.role == AuthUserRole.architect
        ? AppRouter.architectVerification
        : AppRouter.fabricatorVerification;
  }

  Future<dynamic> _completeWhatsappVerification({
    required String? sessionId,
    required String smsCode,
    required String phoneNumber,
    required String flow,
    required String fullName,
    required AuthSignUpDraft draft,
    required bool allowGuestProfileCompletion,
  }) async {
    final resolvedSessionId = (sessionId ?? '').trim();
    if (resolvedSessionId.isEmpty) {
      throw FirebaseAuthException(
        code: 'session-expired',
        message: 'The WhatsApp OTP session expired. Please resend the OTP.',
      );
    }
    final verification = await _verifyHybridOtp(
      sessionId: resolvedSessionId,
      otp: smsCode,
      phoneNumber: phoneNumber,
      flow: flow,
      allowProfileCompletion: allowGuestProfileCompletion,
      fullName: fullName.isEmpty ? null : fullName,
      city: draft.city.trim().isEmpty ? null : draft.city.trim(),
    );
    if (verification.hasCustomToken) {
      await _signInWithCustomToken(verification.customToken!);
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await mergeFabricatorUserDocAfterPhoneSignIn(
          user: user,
          phoneNumber: phoneNumber,
          fullNameFromSignup: fullName.isEmpty ? null : fullName,
          cityFromSignup: draft.city.trim().isEmpty ? null : draft.city.trim(),
        );
      }
    }
    if (verification.status == 'signup_created' ||
        verification.status == 'signin_success' ||
        verification.status == 'legacy_migration_completed' ||
        (verification.status == 'signin_no_account' &&
            allowGuestProfileCompletion)) {
      return PhoneVerificationCompletion(
        hadExistingAccount: verification.hadExistingAccount,
      );
    }
    if (verification.status == 'signin_no_account') {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'This phone session could not be finalized. Please try again.',
      );
    }
    if (verification.status == 'phone_conflict' ||
        verification.status == 'signup_phone_exists') {
      throw FirebaseAuthException(
        code: 'phone-conflict',
        message: verification.message,
      );
    }
    return _finalizeVerifiedOtpSession(
      phoneNumber: phoneNumber,
      fullNameFromSignup: fullName.isEmpty ? null : fullName,
      cityFromSignup: draft.city.trim().isEmpty ? null : draft.city.trim(),
      signUpPassword: draft.password,
    );
  }
}
