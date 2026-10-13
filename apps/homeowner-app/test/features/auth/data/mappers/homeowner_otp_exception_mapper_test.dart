import 'package:app/features/auth/application/support/homeowner_otp_error_messages.dart';
import 'package:app/features/auth/data/mappers/homeowner_otp_exception_mapper.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_failure.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('native SMS errors preserve actionable failure reasons', () {
    const cases = {
      'invalid-phone-number': HomeownerOtpFailureReason.invalidPhone,
      'invalid-verification-code': HomeownerOtpFailureReason.invalidOtp,
      'session-expired': HomeownerOtpFailureReason.otpExpired,
      'too-many-requests': HomeownerOtpFailureReason.rateLimited,
      'network-request-failed': HomeownerOtpFailureReason.network,
      'operation-not-allowed': HomeownerOtpFailureReason.serverConfiguration,
    };
    for (final entry in cases.entries) {
      final failure = mapHomeownerOtpException(
        FirebaseAuthException(code: entry.key),
        endpoint: 'signInWithPhoneCredential',
      );
      expect(failure.reason, entry.value);
    }
  });
  test('maps callable unauthenticated to App Check rejection', () {
    final failure = mapHomeownerOtpException(
      FirebaseFunctionsException(
        code: 'unauthenticated',
        message: 'Unauthenticated',
      ),
      endpoint: 'requestHybridOtp',
    );

    expect(failure.reason, HomeownerOtpFailureReason.appCheckRejected);
    expect(failure.code, 'unauthenticated');
  });

  test('never exposes raw unauthenticated text to users', () {
    final message = homeownerOtpFailureMessage(
      HomeownerOtpFailureReason.appCheckRejected,
      debugInstallation: true,
    );

    expect(message, isNot(contains('Unauthenticated')));
    expect(message, contains('Firebase App Check'));
    expect(
      homeownerOtpFailureTitle(HomeownerOtpFailureReason.appCheckRejected),
      'App verification required',
    );
  });

  test('maps unavailable to a retryable network failure', () {
    final failure = mapHomeownerOtpException(
      FirebaseFunctionsException(
        code: 'unavailable',
        message: 'Service unavailable',
      ),
      endpoint: 'verifyHybridOtp',
    );

    expect(failure.reason, HomeownerOtpFailureReason.network);
  });
}
