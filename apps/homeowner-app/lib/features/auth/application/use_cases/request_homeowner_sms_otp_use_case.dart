import 'dart:async';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/models/homeowner_auth_navigation_target.dart';
import 'package:app/features/auth/application/models/homeowner_phone_entry_result.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_failure.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/domain/repositories/homeowner_auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Independent Firebase SMS verification; never requests a WhatsApp session.
class RequestHomeownerSmsOtpUseCase {
  RequestHomeownerSmsOtpUseCase(this.repository, this.storage);
  final HomeownerAuthRepository repository;
  final LocalStorageService storage;

  Future<HomeownerPhoneEntryResult> call({
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String fullName,
    required String city,
    required bool allowProfileCompletion,
  }) async {
    final completion = Completer<HomeownerPhoneEntryResult>();
    var handlingCallback = false;
    void settle(Future<HomeownerPhoneEntryResult> Function() action) {
      if (handlingCallback || completion.isCompleted) return;
      handlingCallback = true;
      unawaited(() async {
        try {
          completion.complete(await action());
        } catch (error, stack) {
          completion.completeError(error, stack);
        }
      }());
    }

    Future<HomeownerPhoneEntryResult> codeSent(String verificationId) async {
      await storage.updatePendingPhoneAuthHybridState(
        channel: 'phone',
        verificationId: verificationId,
        sessionId: '',
        cooldownSeconds: 60,
        resendAttempt: 0,
        phoneFallbackUnlocked: true,
      );
      return HomeownerPhoneEntryResult(
        message: 'A verification code was sent by SMS.',
        navigation: HomeownerAuthNavigationTarget(
          routeName: '',
          arguments: {
            'phoneNumber': phoneNumber,
            'flow': flow.value,
            'fullName': fullName,
            'city': city,
            'channel': 'phone',
            'verificationId': verificationId,
            'cooldownSeconds': 60,
            'phoneFallbackUnlocked': true,
            if (allowProfileCompletion) 'allowProfileCompletion': true,
          },
        ),
      );
    }

    try {
      unawaited(
        repository
            .verifyPhoneNumber(
              phoneNumber: phoneNumber,
              verificationCompleted: (credential) => settle(() async {
                await repository.signInWithPhoneCredential(credential);
                final resolution = await repository.finalizeOtpAuth(
                  OtpAuthFinalizeRequest(
                    flow: flow,
                    phoneE164: phoneNumber,
                    signupDraft: flow == HomeownerOtpAuthFlow.signup
                        ? OtpSignupDraft(fullName: fullName, city: city)
                        : null,
                    allowProfileCompletion:
                        flow == HomeownerOtpAuthFlow.signin &&
                        allowProfileCompletion,
                  ),
                );
                await storage.clearPendingPhoneAuth();
                return HomeownerPhoneEntryResult(
                  message: 'Phone verified.',
                  resolution: resolution,
                );
              }),
              verificationFailed: (error) => settle(() async => throw error),
              codeSent: (id, _) => settle(() => codeSent(id)),
              codeAutoRetrievalTimeout: (id) => settle(() => codeSent(id)),
            )
            .catchError((Object error, StackTrace stack) {
              settle(() async => Error.throwWithStackTrace(error, stack));
            }),
      );
      return await completion.future.timeout(const Duration(seconds: 90));
    } catch (error) {
      // Ignore callbacks arriving after a terminal failure/timeout.
      handlingCallback = true;
      await storage.clearPendingPhoneAuth();
      if (error is HomeownerOtpException) rethrow;
      if (error is FirebaseAuthException) {
        throw HomeownerOtpException.phone(code: error.code, cause: error);
      }
      throw HomeownerOtpException(
        reason: error is TimeoutException
            ? HomeownerOtpFailureReason.network
            : HomeownerOtpFailureReason.unknown,
        cause: error,
      );
    }
  }
}
