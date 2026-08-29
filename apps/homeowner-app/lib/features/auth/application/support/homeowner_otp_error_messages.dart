import 'package:app/features/auth/domain/models/homeowner_otp_failure.dart';
import 'package:flutter/foundation.dart';

String homeownerOtpFailureTitle(HomeownerOtpFailureReason? reason) {
  return reason == HomeownerOtpFailureReason.appCheckRejected
      ? 'App verification required'
      : 'Verification failed';
}

String homeownerOtpFailureMessage(
  HomeownerOtpFailureReason? reason, {
  bool? debugInstallation,
}) {
  switch (reason) {
    case HomeownerOtpFailureReason.appCheckRejected:
      return (debugInstallation ?? kDebugMode)
          ? 'This development installation is not registered with Firebase App Check. Register this device, then try again. No WhatsApp OTP was sent.'
          : 'Please update Get Estimates from the official store and try again.';
    case HomeownerOtpFailureReason.network:
      return 'No internet connection was available. Check your network and try again.';
    case HomeownerOtpFailureReason.whatsappDelivery:
      return 'WhatsApp could not deliver the verification code right now. Please try again.';
    case HomeownerOtpFailureReason.invalidPhone:
      return 'Enter a valid WhatsApp number and try again.';
    case HomeownerOtpFailureReason.otpExpired:
      return 'This WhatsApp code has expired. Request a new code to continue.';
    case HomeownerOtpFailureReason.invalidOtp:
      return 'The WhatsApp code is incorrect. Check it and try again.';
    case HomeownerOtpFailureReason.rateLimited:
      return 'Too many verification attempts. Please wait a few minutes before trying again.';
    case HomeownerOtpFailureReason.serverConfiguration:
      return 'Verification is temporarily unavailable. Please try again shortly.';
    case HomeownerOtpFailureReason.unknown:
    case null:
      return 'We could not complete WhatsApp verification. Please try again.';
  }
}
