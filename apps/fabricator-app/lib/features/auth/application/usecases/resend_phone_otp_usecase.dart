import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/models/phone_verification_flow_result.dart';
import 'package:app/features/auth/application/support/phone_auth_error_messages.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/entities/auth_session_user.dart';
import 'package:app/features/auth/domain/usecases/clear_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/complete_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/request_hybrid_otp_usecase.dart';
import 'package:app/features/auth/domain/usecases/resolve_post_auth_route_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/set_auth_logged_in_usecase.dart';
import 'package:app/features/auth/domain/usecases/update_pending_phone_verification_hybrid_state_usecase.dart';
import 'package:app/features/auth/domain/usecases/update_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/verify_phone_number_usecase.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ResendPhoneOtpUseCase {
  ResendPhoneOtpUseCase(
    this._savePendingPhoneVerification,
    this._requestHybridOtp,
    this._verifyPhoneNumber,
    this._completePhoneVerification,
    this._clearPendingPhoneVerification,
    this._setAuthLoggedIn,
    this._resolvePostAuthRoute,
    this._updatePendingPhoneVerification,
    this._updatePendingPhoneVerificationHybridState,
  );

  final SavePendingPhoneVerificationUseCase _savePendingPhoneVerification;
  final RequestHybridOtpUseCase _requestHybridOtp;
  final VerifyPhoneNumberUseCase _verifyPhoneNumber;
  final CompletePhoneVerificationUseCase _completePhoneVerification;
  final ClearPendingPhoneVerificationUseCase _clearPendingPhoneVerification;
  final SetAuthLoggedInUseCase _setAuthLoggedIn;
  final ResolvePostAuthRouteUseCase _resolvePostAuthRoute;
  final UpdatePendingPhoneVerificationUseCase _updatePendingPhoneVerification;
  final UpdatePendingPhoneVerificationHybridStateUseCase
  _updatePendingPhoneVerificationHybridState;

  Future<Result<PhoneVerificationFlowResult>> call({
    required String phoneNumber,
    required String flow,
    required AuthSignUpDraft draft,
    required String currentChannel,
    String fullNameOverride = '',
    bool allowGuestProfileCompletion = false,
    bool phoneFallbackUnlocked = false,
  }) async {
    final fullName = fullNameOverride.trim().isNotEmpty
        ? fullNameOverride.trim()
        : draft.fullName;

    if (currentChannel == 'whatsapp' && !phoneFallbackUnlocked) {
      final hybridRequest = await _requestHybridOtp(
        phoneNumber: phoneNumber,
        flow: flow,
        requestedRole: _requestedRole(draft),
        displayName: fullName,
      );
      if (hybridRequest.isWhatsapp) {
        await _updatePendingPhoneVerificationHybridState(
          channel: 'whatsapp',
          sessionId: hybridRequest.sessionId,
          cooldownSeconds: hybridRequest.cooldownSeconds,
          resendAttempt: hybridRequest.resendAttempt,
          phoneFallbackUnlocked: false,
          verificationId: '',
        );
        return Success(
          PhoneVerificationFlowResult(
            message: hybridRequest.message,
            navigation: AuthNavigationResult(
              routeName: '',
              arguments: <String, dynamic>{
                'channel': 'whatsapp',
                'sessionId': hybridRequest.sessionId,
                'cooldownSeconds': hybridRequest.cooldownSeconds,
                'resendAttempt': hybridRequest.resendAttempt,
                'phoneFallbackUnlocked': false,
              },
            ),
          ),
        );
      }

      await _savePendingPhoneVerification(
        phoneNumber: phoneNumber,
        flow: flow,
        fullName: fullName,
        city: draft.city,
        allowProfileCompletion: allowGuestProfileCompletion,
        channel: 'phone',
        cooldownSeconds: hybridRequest.cooldownSeconds,
        resendAttempt: hybridRequest.resendAttempt,
        phoneFallbackUnlocked: true,
      );
    } else {
      await _savePendingPhoneVerification(
        phoneNumber: phoneNumber,
        flow: flow,
        fullName: fullName,
        city: draft.city,
        allowProfileCompletion: allowGuestProfileCompletion,
        channel: 'phone',
        cooldownSeconds: 180,
        phoneFallbackUnlocked: true,
      );
    }

    final completer = Completer<Result<PhoneVerificationFlowResult>>();

    Future<void> completeWithFailure(String message) async {
      await _clearPendingPhoneVerification();
      if (!completer.isCompleted) {
        completer.complete(
          ResultFailure<PhoneVerificationFlowResult>(AuthFailure(message)),
        );
      }
    }

    await _verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (AuthPhoneCredential credential) async {
        try {
          final completion = await _completePhoneVerification(
            credential: credential,
            phoneNumber: phoneNumber,
            fullNameFromSignup: fullName.isEmpty ? null : fullName,
            cityFromSignup: draft.city.trim().isEmpty
                ? null
                : draft.city.trim(),
            signUpPassword: draft.password,
          );
          await _clearPendingPhoneVerification();
          await _setAuthLoggedIn(true);
          final isNewGuestAccount =
              allowGuestProfileCompletion && !completion.hadExistingAccount;
          final route = await _resolvePostAuthRoute();
          if (!completer.isCompleted) {
            completer.complete(
              Success(
                PhoneVerificationFlowResult(
                  message: isNewGuestAccount
                      ? 'Your phone was verified. Add your details to continue.'
                      : 'Your phone was verified successfully.',
                  navigation: AuthNavigationResult(
                    routeName: isNewGuestAccount
                        ? _profileCompletionRoute(draft)
                        : route,
                    requiresGuestProfileCompletion: isNewGuestAccount,
                    arguments: <String, dynamic>{
                      'phoneNumber': phoneNumber,
                      if (fullName.isNotEmpty) 'fullName': fullName,
                      if (draft.city.trim().isNotEmpty)
                        'city': draft.city.trim(),
                    },
                  ),
                ),
              ),
            );
          }
        } on FirebaseAuthException catch (error) {
          await completeWithFailure(
            friendlyPhoneAuthVerificationMessage(error),
          );
        } catch (_) {
          await completeWithFailure(
            'We could not verify this phone number. Please try again.',
          );
        }
      },
      verificationFailed: (Object error) async {
        await completeWithFailure(
          error is FirebaseAuthException
              ? friendlyPhoneAuthVerificationMessage(error)
              : 'We could not verify this phone number. Please try again.',
        );
      },
      codeSent: (String verificationId, int? resendToken) async {
        await _updatePendingPhoneVerification(verificationId);
        if (!completer.isCompleted) {
          completer.complete(
            Success(
              PhoneVerificationFlowResult(
                message: 'A new OTP has been sent to your phone.',
                navigation: AuthNavigationResult(
                  routeName: '',
                  arguments: <String, dynamic>{
                    'verificationId': verificationId,
                    'channel': 'phone',
                    'cooldownSeconds': 180,
                    'phoneFallbackUnlocked': true,
                  },
                ),
              ),
            ),
          );
        }
      },
      codeAutoRetrievalTimeout: (_) async {
        if (!completer.isCompleted) {
          await completeWithFailure(
            'We could not verify this phone number. Please try again.',
          );
        }
      },
    );

    return completer.future;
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
