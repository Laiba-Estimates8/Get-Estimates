import 'package:app/core/errors/failures.dart';
import 'package:app/features/auth/domain/entities/otp_auth_failure.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

OtpAuthFailureReason? otpAuthFailureReasonFromFailure(Failure failure) {
  final code = failure is AuthFailure ? failure.code : null;
  if (code == null) return null;
  for (final reason in OtpAuthFailureReason.values) {
    if (reason.name == code) return reason;
  }
  return null;
}

String otpAuthFailureMessage(
  OtpAuthFailureReason? reason, {
  bool? debugInstallation,
}) {
  switch (reason) {
    case OtpAuthFailureReason.appCheckRejected:
      final isDebug = debugInstallation ?? kDebugMode;
      return isDebug
          ? 'This development installation is not registered with Firebase App Check. Register this device, then try again. No WhatsApp OTP was sent.'
          : 'Please update Get Estimates from the official store and try again.';
    case OtpAuthFailureReason.network:
      return 'No internet connection was available. Check your network and try again.';
    case OtpAuthFailureReason.whatsappDelivery:
      return 'WhatsApp could not deliver the verification code right now. Please try again.';
    case OtpAuthFailureReason.invalidPhone:
      return 'Enter a valid WhatsApp number and try again.';
    case OtpAuthFailureReason.otpExpired:
      return 'This WhatsApp code has expired. Request a new code to continue.';
    case OtpAuthFailureReason.invalidOtp:
      return 'The WhatsApp code is incorrect. Check it and try again.';
    case OtpAuthFailureReason.rateLimited:
      return 'Too many verification attempts. Please wait a few minutes before trying again.';
    case OtpAuthFailureReason.sessionExpired:
      return 'Your WhatsApp verification session expired. Request a new code to continue.';
    case OtpAuthFailureReason.serverConfiguration:
      return 'Verification is temporarily unavailable. Please try again shortly.';
    case OtpAuthFailureReason.unknown:
    case null:
      return 'We could not complete WhatsApp verification. Please try again.';
  }
}

String otpAuthFailureTitle(OtpAuthFailureReason? reason) {
  return reason == OtpAuthFailureReason.appCheckRejected
      ? 'App verification required'
      : 'Verification failed';
}

AuthFailure authFailureFromOtpException(OtpAuthException error) {
  return AuthFailure(
    otpAuthFailureMessage(error.reason),
    code: error.reason.name,
    cause: error,
  );
}

AuthFailure authFailureFromFirebaseAuthException(FirebaseAuthException error) {
  switch (error.code) {
    case 'invalid-verification-code':
      return const AuthFailure(
        'The WhatsApp code is incorrect. Check it and try again.',
        code: 'invalidOtp',
      );
    case 'session-expired':
    case 'invalid-verification-id':
    case 'no-current-user':
      return const AuthFailure(
        'Your WhatsApp verification session expired. Request a new code to continue.',
        code: 'sessionExpired',
      );
    case 'phone-conflict':
    case 'credential-already-in-use':
      return const AuthFailure(
        'This WhatsApp number is already linked to another Get Estimates account. Please use the original account or contact support.',
        code: 'serverConfiguration',
      );
    default:
      return const AuthFailure(
        'We could not complete WhatsApp verification. Please try again.',
        code: 'serverConfiguration',
      );
  }
}
