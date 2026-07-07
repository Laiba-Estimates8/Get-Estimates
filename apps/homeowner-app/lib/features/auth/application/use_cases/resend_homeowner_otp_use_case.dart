import 'dart:async';

import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/models/homeowner_auth_navigation_target.dart';
import 'package:app/features/auth/application/models/homeowner_otp_result.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:app/features/auth/domain/repositories/homeowner_auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ResendHomeownerOtpUseCase {
  ResendHomeownerOtpUseCase(this._repository, [LocalStorageService? storage])
    : _storage = storage ?? LocalStorageService.instance;

  final HomeownerAuthRepository _repository;
  final LocalStorageService _storage;

  Future<HomeownerOtpResult> call({
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String currentChannel,
    required String fullName,
    required String city,
    required bool allowProfileCompletion,
    required bool phoneFallbackUnlocked,
  }) async {
    if (currentChannel == 'whatsapp' && !phoneFallbackUnlocked) {
      final hybridRequest = await _repository.requestHybridOtp(
        phoneNumber: phoneNumber,
        flow: flow.value,
        requestedRole: 'homeowner',
        displayName: fullName,
        preferredChannel: 'whatsapp',
      );

      if (hybridRequest.channel == 'whatsapp') {
        await _storage.updatePendingPhoneAuthHybridState(
          channel: 'whatsapp',
          sessionId: hybridRequest.sessionId,
          cooldownSeconds: hybridRequest.cooldownSeconds,
          resendAttempt: hybridRequest.resendAttempt,
          phoneFallbackUnlocked: false,
          verificationId: '',
        );
        return HomeownerOtpResult(
          message: hybridRequest.message,
          navigation: HomeownerAuthNavigationTarget(
            routeName: '',
            arguments: <String, Object?>{
              'channel': 'whatsapp',
              'sessionId': hybridRequest.sessionId,
              'cooldownSeconds': hybridRequest.cooldownSeconds,
              'resendAttempt': hybridRequest.resendAttempt,
              'phoneFallbackUnlocked': false,
            },
          ),
        );
      }

      await _storage.updatePendingPhoneAuthHybridState(
        channel: 'phone',
        sessionId: '',
        cooldownSeconds: hybridRequest.cooldownSeconds,
        resendAttempt: hybridRequest.resendAttempt,
        phoneFallbackUnlocked: true,
        verificationId: '',
      );
      return _startPhoneFallbackResend(
        phoneNumber: phoneNumber,
        flow: flow,
        fullName: fullName,
        city: city,
        allowProfileCompletion: allowProfileCompletion,
        cooldownSeconds: hybridRequest.cooldownSeconds,
        resendAttempt: hybridRequest.resendAttempt,
      );
    }

    await _storage.updatePendingPhoneAuthHybridState(
      channel: 'phone',
      sessionId: '',
      cooldownSeconds: 180,
      resendAttempt: 3,
      phoneFallbackUnlocked: true,
      verificationId: '',
    );
    return _startPhoneFallbackResend(
      phoneNumber: phoneNumber,
      flow: flow,
      fullName: fullName,
      city: city,
      allowProfileCompletion: allowProfileCompletion,
      cooldownSeconds: 180,
      resendAttempt: 3,
    );
  }

  Future<HomeownerOtpResult> _startPhoneFallbackResend({
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String fullName,
    required String city,
    required bool allowProfileCompletion,
    required int cooldownSeconds,
    required int resendAttempt,
  }) async {
    final completer = Completer<HomeownerOtpResult>();

    Future<void> fail(String message) async {
      await _storage.clearPendingPhoneAuth();
      if (!completer.isCompleted) {
        completer.complete(HomeownerOtpResult(message: message));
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
              HomeownerOtpResult(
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
            HomeownerOtpResult(
              message:
                  'WhatsApp attempts are used. A new OTP has been sent to your phone.',
              navigation: HomeownerAuthNavigationTarget(
                routeName: '',
                arguments: <String, Object?>{
                  'verificationId': verificationId,
                  'channel': 'phone',
                  'cooldownSeconds': cooldownSeconds,
                  'resendAttempt': resendAttempt,
                  'phoneFallbackUnlocked': true,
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
