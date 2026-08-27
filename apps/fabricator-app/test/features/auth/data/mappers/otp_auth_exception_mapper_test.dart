import 'package:app/features/auth/data/mappers/otp_auth_exception_mapper.dart';
import 'package:app/features/auth/application/support/otp_auth_error_messages.dart';
import 'package:app/features/auth/domain/entities/otp_auth_failure.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps unauthenticated OTP callable failures to App Check rejection', () {
    final failure = mapOtpAuthException(
      FirebaseFunctionsException(
        code: 'unauthenticated',
        message: 'Unauthenticated',
      ),
      endpoint: 'requestHybridOtp',
    );

    expect(failure.reason, OtpAuthFailureReason.appCheckRejected);
    expect(failure.code, 'unauthenticated');
  });

  test('maps verification failures to incorrect OTP', () {
    final failure = mapOtpAuthException(
      FirebaseFunctionsException(
        code: 'invalid-argument',
        message: 'Incorrect OTP',
      ),
      endpoint: 'verifyHybridOtp',
    );

    expect(failure.reason, OtpAuthFailureReason.invalidOtp);
  });

  test('uses a safe App Check message for rejected debug installations', () {
    final message = otpAuthFailureMessage(
      OtpAuthFailureReason.appCheckRejected,
      debugInstallation: true,
    );

    expect(message, contains('No WhatsApp OTP was sent'));
    expect(message, isNot(contains('Unauthenticated')));
    expect(
      otpAuthFailureTitle(OtpAuthFailureReason.appCheckRejected),
      'App verification required',
    );
  });

  test('does not expose Firebase Auth details after custom-token sign-in', () {
    final failure = authFailureFromFirebaseAuthException(
      FirebaseAuthException(
        code: 'internal-error',
        message: 'private Firebase implementation detail',
      ),
    );

    expect(failure.code, 'serverConfiguration');
    expect(failure.message, isNot(contains('private Firebase')));
  });
}
