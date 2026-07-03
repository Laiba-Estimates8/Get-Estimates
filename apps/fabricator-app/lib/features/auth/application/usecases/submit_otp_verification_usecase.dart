import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/support/phone_auth_error_messages.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/usecases/clear_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/complete_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/create_phone_credential_usecase.dart';
import 'package:app/features/auth/domain/usecases/resolve_post_auth_route_usecase.dart';
import 'package:app/features/auth/domain/usecases/set_auth_logged_in_usecase.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SubmitOtpVerificationUseCase {
  SubmitOtpVerificationUseCase(
    this._createPhoneCredential,
    this._completePhoneVerification,
    this._clearPendingPhoneVerification,
    this._setAuthLoggedIn,
    this._resolvePostAuthRoute,
  );

  final CreatePhoneCredentialUseCase _createPhoneCredential;
  final CompletePhoneVerificationUseCase _completePhoneVerification;
  final ClearPendingPhoneVerificationUseCase _clearPendingPhoneVerification;
  final SetAuthLoggedInUseCase _setAuthLoggedIn;
  final ResolvePostAuthRouteUseCase _resolvePostAuthRoute;

  Future<Result<AuthNavigationResult>> call({
    required String verificationId,
    required String smsCode,
    required String phoneNumber,
    required AuthSignUpDraft draft,
    String fullNameOverride = '',
    bool allowGuestProfileCompletion = false,
  }) async {
    try {
      final credential = _createPhoneCredential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      final fullName = fullNameOverride.trim().isNotEmpty
          ? fullNameOverride.trim()
          : draft.fullName.trim();
      final completion = await _completePhoneVerification(
        credential: credential,
        phoneNumber: phoneNumber,
        fullNameFromSignup: fullName.isEmpty ? null : fullName,
        cityFromSignup: draft.city.trim().isEmpty ? null : draft.city.trim(),
        signUpPassword: draft.password,
      );
      await _clearPendingPhoneVerification();
      await _setAuthLoggedIn(true);
      if (allowGuestProfileCompletion && !completion.hadExistingAccount) {
        return Success(
          AuthNavigationResult(
            routeName: AppRouter.fabricatorVerification,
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
    } catch (_) {
      return const ResultFailure<AuthNavigationResult>(
        AuthFailure('Verification failed. Please try again.'),
      );
    }
  }
}
