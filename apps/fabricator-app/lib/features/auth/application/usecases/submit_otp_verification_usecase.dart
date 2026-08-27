import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/support/otp_auth_error_messages.dart';
import 'package:app/features/auth/data/datasources/phone_signup_profile_sync.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/entities/otp_auth_failure.dart';
import 'package:app/features/auth/domain/entities/phone_verification_completion.dart';
import 'package:app/features/auth/domain/usecases/clear_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/resolve_post_auth_route_usecase.dart';
import 'package:app/features/auth/domain/usecases/set_auth_logged_in_usecase.dart';
import 'package:app/features/auth/domain/usecases/sign_in_with_custom_token_usecase.dart';
import 'package:app/features/auth/domain/usecases/verify_hybrid_otp_usecase.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SubmitOtpVerificationUseCase {
  const SubmitOtpVerificationUseCase(
    this._verifyHybridOtp,
    this._signInWithCustomToken,
    this._clearPendingPhoneVerification,
    this._setAuthLoggedIn,
    this._resolvePostAuthRoute,
  );

  final VerifyHybridOtpUseCase _verifyHybridOtp;
  final SignInWithCustomTokenUseCase _signInWithCustomToken;
  final ClearPendingPhoneVerificationUseCase _clearPendingPhoneVerification;
  final SetAuthLoggedInUseCase _setAuthLoggedIn;
  final ResolvePostAuthRouteUseCase _resolvePostAuthRoute;

  Future<Result<AuthNavigationResult>> call({
    required String verificationId,
    required String smsCode,
    required String phoneNumber,
    required String flow,
    required AuthSignUpDraft draft,
    String channel = 'whatsapp',
    String? sessionId,
    String fullNameOverride = '',
    bool allowGuestProfileCompletion = false,
  }) async {
    if (channel.trim().toLowerCase() != 'whatsapp') {
      return const ResultFailure<AuthNavigationResult>(
        AuthFailure(
          'WhatsApp verification is required. Please request a new code.',
          code: 'sessionExpired',
        ),
      );
    }

    try {
      final fullName = fullNameOverride.trim().isNotEmpty
          ? fullNameOverride.trim()
          : draft.fullName.trim();
      final completion = await _completeWhatsappVerification(
        sessionId: sessionId,
        smsCode: smsCode,
        phoneNumber: phoneNumber,
        flow: flow,
        fullName: fullName,
        draft: draft,
        allowGuestProfileCompletion: allowGuestProfileCompletion,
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
    } on OtpAuthException catch (error) {
      return ResultFailure<AuthNavigationResult>(
        authFailureFromOtpException(error),
      );
    } on FirebaseAuthException catch (error) {
      return ResultFailure<AuthNavigationResult>(
        authFailureFromFirebaseAuthException(error),
      );
    } catch (_) {
      return const ResultFailure<AuthNavigationResult>(
        AuthFailure(
          'Your WhatsApp code was accepted, but your profile could not be completed. Please try again.',
          code: 'serverConfiguration',
        ),
      );
    }
  }

  Future<PhoneVerificationCompletion> _completeWhatsappVerification({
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
      throw const OtpAuthException(
        reason: OtpAuthFailureReason.sessionExpired,
        code: 'session-expired',
      );
    }

    final verification = await _verifyHybridOtp(
      sessionId: resolvedSessionId,
      otp: smsCode,
      phoneNumber: phoneNumber,
      flow: flow,
      requestedRole: _requestedRole(draft),
      allowProfileCompletion: allowGuestProfileCompletion,
      fullName: fullName.isEmpty ? null : fullName,
      city: draft.city.trim().isEmpty ? null : draft.city.trim(),
    );
    if (!verification.hasCustomToken) {
      throw const OtpAuthException(
        reason: OtpAuthFailureReason.serverConfiguration,
        code: 'custom-token-missing',
      );
    }

    await _signInWithCustomToken(verification.customToken!);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'The verified WhatsApp session could not be signed in.',
      );
    }
    await mergeFabricatorUserDocAfterOtpSignIn(
      user: user,
      phoneNumber: phoneNumber,
      fullNameFromSignup: fullName.isEmpty ? null : fullName,
      cityFromSignup: draft.city.trim().isEmpty ? null : draft.city.trim(),
    );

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
        message:
            'This WhatsApp session could not be finalized. Please try again.',
      );
    }
    if (verification.status == 'phone_conflict' ||
        verification.status == 'signup_phone_exists') {
      throw FirebaseAuthException(
        code: 'phone-conflict',
        message: verification.message,
      );
    }
    throw const OtpAuthException(
      reason: OtpAuthFailureReason.serverConfiguration,
      code: 'unknown-verification-status',
    );
  }

  String _profileCompletionRoute(AuthSignUpDraft draft) {
    return draft.role == AuthUserRole.architect
        ? AppRouter.architectVerification
        : AppRouter.fabricatorVerification;
  }

  String _requestedRole(AuthSignUpDraft draft) {
    return draft.role == AuthUserRole.architect ? 'architect' : 'fabricator';
  }
}
