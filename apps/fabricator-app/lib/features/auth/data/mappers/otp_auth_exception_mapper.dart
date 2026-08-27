import 'dart:async';

import 'package:app/features/auth/domain/entities/otp_auth_failure.dart';
import 'package:cloud_functions/cloud_functions.dart';

OtpAuthException mapOtpAuthException(Object error, {required String endpoint}) {
  if (error is OtpAuthException) return error;

  if (error is FirebaseFunctionsException) {
    final code = error.code.trim().toLowerCase();
    final message = (error.message ?? '').trim().toLowerCase();
    final isVerification = endpoint == 'verifyHybridOtp';

    if (code == 'unauthenticated') {
      return OtpAuthException(
        reason: OtpAuthFailureReason.appCheckRejected,
        code: code,
        cause: error,
      );
    }
    if (code == 'resource-exhausted' ||
        code == 'aborted' ||
        message.contains('too many') ||
        message.contains('rate limit')) {
      return OtpAuthException(
        reason: OtpAuthFailureReason.rateLimited,
        code: code,
        cause: error,
      );
    }
    if (code == 'unavailable' ||
        code == 'deadline-exceeded' ||
        message.contains('network') ||
        message.contains('timed out')) {
      return OtpAuthException(
        reason: OtpAuthFailureReason.network,
        code: code,
        cause: error,
      );
    }
    if (isVerification &&
        (message.contains('expired') || code == 'not-found')) {
      return OtpAuthException(
        reason: OtpAuthFailureReason.otpExpired,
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
      return OtpAuthException(
        reason: OtpAuthFailureReason.invalidOtp,
        code: code,
        cause: error,
      );
    }
    if (!isVerification &&
        (code == 'invalid-argument' &&
            (message.contains('phone') || message.contains('number')))) {
      return OtpAuthException(
        reason: OtpAuthFailureReason.invalidPhone,
        code: code,
        cause: error,
      );
    }
    if (!isVerification &&
        (code == 'failed-precondition' ||
            code == 'internal' ||
            message.contains('whatsapp') ||
            message.contains('delivery'))) {
      return OtpAuthException(
        reason: OtpAuthFailureReason.whatsappDelivery,
        code: code,
        cause: error,
      );
    }
    return OtpAuthException(
      reason: OtpAuthFailureReason.serverConfiguration,
      code: code,
      cause: error,
    );
  }

  if (error is TimeoutException) {
    return OtpAuthException(
      reason: OtpAuthFailureReason.network,
      code: 'timeout',
      cause: error,
    );
  }

  return OtpAuthException(reason: OtpAuthFailureReason.unknown, cause: error);
}
