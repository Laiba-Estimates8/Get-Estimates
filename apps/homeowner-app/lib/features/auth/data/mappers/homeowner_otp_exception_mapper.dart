import 'dart:async';

import 'package:app/features/auth/domain/models/homeowner_otp_failure.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

HomeownerOtpException mapHomeownerOtpException(
  Object error, {
  required String endpoint,
}) {
  if (error is HomeownerOtpException) return error;
  if (error is FirebaseAuthException) {
    return HomeownerOtpException.phone(code: error.code, cause: error);
  }

  if (error is FirebaseFunctionsException) {
    final code = error.code.trim().toLowerCase();
    final message = (error.message ?? '').trim().toLowerCase();
    final isVerification = endpoint == 'verifyHybridOtp';

    if (code == 'unauthenticated') {
      return HomeownerOtpException(
        reason: HomeownerOtpFailureReason.appCheckRejected,
        code: code,
        cause: error,
      );
    }
    if (code == 'resource-exhausted' ||
        code == 'aborted' ||
        message.contains('too many') ||
        message.contains('rate limit')) {
      return HomeownerOtpException(
        reason: HomeownerOtpFailureReason.rateLimited,
        code: code,
        cause: error,
      );
    }
    if (code == 'unavailable' ||
        code == 'deadline-exceeded' ||
        message.contains('network') ||
        message.contains('timed out')) {
      return HomeownerOtpException(
        reason: HomeownerOtpFailureReason.network,
        code: code,
        cause: error,
      );
    }
    if (isVerification &&
        (message.contains('expired') || code == 'not-found')) {
      return HomeownerOtpException(
        reason: HomeownerOtpFailureReason.otpExpired,
        code: code,
        cause: error,
      );
    }
    if (isVerification &&
        (code == 'invalid-argument' ||
            code == 'failed-precondition' ||
            message.contains('incorrect') ||
            message.contains('invalid otp') ||
            message.contains('invalid code'))) {
      return HomeownerOtpException(
        reason: HomeownerOtpFailureReason.invalidOtp,
        code: code,
        cause: error,
      );
    }
    if (!isVerification &&
        code == 'invalid-argument' &&
        (message.contains('phone') || message.contains('number'))) {
      return HomeownerOtpException(
        reason: HomeownerOtpFailureReason.invalidPhone,
        code: code,
        cause: error,
      );
    }
    if (!isVerification &&
        (code == 'failed-precondition' ||
            code == 'internal' ||
            message.contains('whatsapp') ||
            message.contains('delivery'))) {
      return HomeownerOtpException(
        reason: HomeownerOtpFailureReason.whatsappDelivery,
        code: code,
        cause: error,
      );
    }
    return HomeownerOtpException(
      reason: HomeownerOtpFailureReason.serverConfiguration,
      code: code,
      cause: error,
    );
  }

  if (error is TimeoutException) {
    return HomeownerOtpException(
      reason: HomeownerOtpFailureReason.network,
      code: 'timeout',
      cause: error,
    );
  }

  return HomeownerOtpException(
    reason: HomeownerOtpFailureReason.unknown,
    cause: error,
  );
}
