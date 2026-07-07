import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/models/homeowner_auth_navigation_target.dart';
import 'package:app/features/auth/application/models/homeowner_phone_entry_result.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/domain/repositories/homeowner_auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class StartHomeownerPhoneVerificationUseCase {
  StartHomeownerPhoneVerificationUseCase(
    this._repository, [
    LocalStorageService? storage,
  ]) : _storage = storage ?? LocalStorageService.instance;

  final HomeownerAuthRepository _repository;
  final LocalStorageService _storage;

  Future<HomeownerPhoneEntryResult> call({
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String fullName,
    required String city,
    bool allowProfileCompletion = false,
    String preferredChannel = 'whatsapp',
  }) async {
    await _storage.savePendingPhoneAuth(
      phoneNumber: phoneNumber,
      flow: flow.value,
      fullName: fullName,
      city: city,
      allowProfileCompletion: allowProfileCompletion,
    );

    if (preferredChannel.trim().toLowerCase() == 'phone') {
      await _storage.updatePendingPhoneAuthHybridState(
        channel: 'phone',
        sessionId: '',
        cooldownSeconds: 180,
        resendAttempt: 3,
        phoneFallbackUnlocked: true,
      );
      return _startPhoneFallbackVerification(
        phoneNumber: phoneNumber,
        flow: flow,
        fullName: fullName,
        city: city,
        allowProfileCompletion: allowProfileCompletion,
        cooldownSeconds: 180,
        resendAttempt: 3,
      );
    }

    final result = await _repository.requestHybridOtp(
      phoneNumber: phoneNumber,
      flow: flow.value,
      requestedRole: 'homeowner',
      displayName: fullName,
      preferredChannel: preferredChannel,
    );

    if (result.channel == 'whatsapp') {
      await _storage.updatePendingPhoneAuthHybridState(
        channel: 'whatsapp',
        sessionId: result.sessionId,
        cooldownSeconds: result.cooldownSeconds,
        resendAttempt: result.resendAttempt,
        phoneFallbackUnlocked: false,
        verificationId: '',
      );
      return HomeownerPhoneEntryResult(
        message: result.message,
        navigation: HomeownerAuthNavigationTarget(
          routeName: AppRouter.loginSignupFiveOtpVerification,
          arguments: <String, Object?>{
            'phoneNumber': phoneNumber,
            'flow': flow.value,
            'fullName': fullName,
            'city': city,
            'channel': 'whatsapp',
            'sessionId': result.sessionId,
            'cooldownSeconds': result.cooldownSeconds,
            'resendAttempt': result.resendAttempt,
            if (allowProfileCompletion) 'allowProfileCompletion': true,
          },
        ),
      );
    }

    await _storage.updatePendingPhoneAuthHybridState(
      channel: 'phone',
      sessionId: '',
      cooldownSeconds: result.cooldownSeconds,
      resendAttempt: result.resendAttempt,
      phoneFallbackUnlocked: true,
    );
    return _startPhoneFallbackVerification(
      phoneNumber: phoneNumber,
      flow: flow,
      fullName: fullName,
      city: city,
      allowProfileCompletion: allowProfileCompletion,
      cooldownSeconds: result.cooldownSeconds,
      resendAttempt: result.resendAttempt,
    );
  }

  Future<HomeownerPhoneEntryResult> _startPhoneFallbackVerification({
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String fullName,
    required String city,
    required bool allowProfileCompletion,
    required int cooldownSeconds,
    required int resendAttempt,
  }) async {
    final completer = Completer<HomeownerPhoneEntryResult>();

    Future<void> fail(String message) async {
      await _storage.clearPendingPhoneAuth();
      if (!completer.isCompleted) {
        completer.complete(HomeownerPhoneEntryResult(message: message));
      }
    }

    await _repository.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential credential) async {
        try {
          await _repository.signInWithPhoneCredential(credential);
          final resolution = await _repository.finalizeOtpAuth(
            OtpAuthFinalizeRequest(
              flow: flow,
              phoneE164: phoneNumber,
              signupDraft: flow == HomeownerOtpAuthFlow.signup
                  ? OtpSignupDraft(fullName: fullName, city: city)
                  : null,
              allowProfileCompletion:
                  flow == HomeownerOtpAuthFlow.signin && allowProfileCompletion,
            ),
          );
          if (!completer.isCompleted) {
            completer.complete(
              HomeownerPhoneEntryResult(
                message: 'Phone verification completed.',
                resolution: resolution,
              ),
            );
          }
        } on FirebaseAuthException catch (error) {
          await fail(
            error.message?.trim().isNotEmpty == true
                ? error.message!.trim()
                : 'Verification failed. Please try again.',
          );
        } catch (_) {
          await fail('Verification failed. Please try again.');
        }
      },
      verificationFailed: (FirebaseAuthException error) async {
        await fail(
          error.message?.trim().isNotEmpty == true
              ? error.message!.trim()
              : 'Verification failed. Please try again.',
        );
      },
      codeSent: (String verificationId, int? resendToken) async {
        await _storage.updatePendingPhoneAuthHybridState(
          channel: 'phone',
          sessionId: '',
          cooldownSeconds: cooldownSeconds,
          resendAttempt: resendAttempt,
          phoneFallbackUnlocked: true,
          verificationId: verificationId,
        );
        if (!completer.isCompleted) {
          completer.complete(
            HomeownerPhoneEntryResult(
              message: resendAttempt >= 3
                  ? 'WhatsApp attempts are used. Continue with the OTP we sent to your phone.'
                  : 'Continue with the OTP we sent to your phone.',
              navigation: HomeownerAuthNavigationTarget(
                routeName: AppRouter.loginSignupFiveOtpVerification,
                arguments: <String, Object?>{
                  'verificationId': verificationId,
                  'phoneNumber': phoneNumber,
                  'flow': flow.value,
                  'fullName': fullName,
                  'city': city,
                  'channel': 'phone',
                  'cooldownSeconds': cooldownSeconds,
                  'resendAttempt': resendAttempt,
                  'phoneFallbackUnlocked': true,
                  if (allowProfileCompletion) 'allowProfileCompletion': true,
                },
              ),
            ),
          );
        }
      },
      codeAutoRetrievalTimeout: (_) async {
        await fail('Verification failed. Please try again.');
      },
    );

    return completer.future;
  }
}
