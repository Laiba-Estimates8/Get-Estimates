import 'dart:developer' as developer;

import 'package:app/core/utils/app_debug_log.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

String _redactPhoneNumber(String phone) {
  if (phone.isEmpty || phone.length < 6) return '***';
  return phone.replaceRange(3, phone.length - 2, '*' * (phone.length - 5));
}

String _redactEmail(String? email) {
  if (email == null || email.isEmpty) return '[email redacted]';
  if (!email.contains('@')) return '[invalid-email]';
  final parts = email.split('@');
  if (parts[0].length < 2) return '[email redacted]';
  return '${parts[0][0]}***@${parts[1]}';
}

void logVerifyPhoneNumberRequest(String phase, String phoneNumber) {
  final trimmed = phoneNumber.trim();
  final redacted = _redactPhoneNumber(trimmed);
  final plausibleE164 = RegExp(r'^\+\d{8,15}$').hasMatch(trimmed);
  final pakistanUiPattern = RegExp(r'^\+923\d{9}$').hasMatch(trimmed);
  appDebugLog(
    '[PhoneAuth] verifyPhoneNumber request [$phase]: '
    'phoneNumber="$redacted" charLen=${trimmed.length} '
    'e164ShapeOk=$plausibleE164 pkUiTenDigitPattern=$pakistanUiPattern',
  );
}

void logPhoneAuthAttemptContext({
  required String phase,
  required String phoneNumber,
  String? flow,
  User? currentUser,
  int? forceResendingToken,
}) {
  final trimmed = phoneNumber.trim();
  final app = Firebase.apps.isNotEmpty ? Firebase.app() : null;
  final user = currentUser ?? FirebaseAuth.instance.currentUser;
  final providerIds =
      user?.providerData.map((x) => x.providerId).toList() ?? const <String>[];
  final buf = StringBuffer()
    ..writeln('[PhoneAuth][$phase] Attempt context')
    ..writeln('  platform: ${defaultTargetPlatform.name}')
    ..writeln('  debugMode: $kDebugMode')
    ..writeln('  phoneNumber: ${_redactPhoneNumber(trimmed)}')
    ..writeln('  flow: ${flow ?? ''}')
    ..writeln('  firebaseAppName: ${app?.name ?? '[uninitialized]'}')
    ..writeln('  firebaseProjectId: ${app?.options.projectId ?? '[unknown]'}')
    ..writeln('  firebaseAppId: ${app?.options.appId ?? '[unknown]'}')
    ..writeln('  currentUserPresent: ${user != null}')
    ..writeln('  currentUserUid: ${user?.uid ?? 'null'}')
    ..writeln('  currentUserProviders: ${providerIds.join(',')}')
    ..writeln('  forceResendingTokenPresent: ${forceResendingToken != null}');
  appDebugLog(buf.toString());
}

void logPhoneAuthCallback(
  String phase, {
  int? elapsedMs,
  String? verificationId,
  int? resendToken,
}) {
  final verificationIdLength = verificationId?.length;
  appDebugLog(
    '[PhoneAuth][$phase] callback '
    'elapsedMs=${elapsedMs ?? -1} '
    'verificationIdLength=${verificationIdLength ?? -1} '
    'resendTokenPresent=${resendToken != null}',
  );
}

void logPhoneAuthException(
  String phase,
  FirebaseAuthException e, {
  StackTrace? stackTrace,
}) {
  final buf = StringBuffer()
    ..writeln('[PhoneAuth][$phase] FirebaseAuthException')
    ..writeln('  plugin: ${e.plugin}')
    ..writeln('  code: ${e.code}')
    ..writeln('  message: ${e.message}')
    ..writeln('  email: ${_redactEmail(e.email)}')
    ..writeln(
      '  phoneNumber: ${e.phoneNumber != null ? _redactPhoneNumber(e.phoneNumber!) : 'null'}',
    )
    ..writeln('  tenantId: ${e.tenantId}')
    ..writeln('  toString: $e');

  appDebugLog(buf.toString());

  if (kDebugMode) {
    developer.log(
      buf.toString().trimRight(),
      name: 'PhoneAuth',
      error: e,
      stackTrace: stackTrace ?? StackTrace.current,
    );
  }

  appDebugStack(
    label: '[PhoneAuth][$phase]',
    stackTrace: stackTrace ?? StackTrace.current,
    maxFrames: 25,
  );
}

String friendlyPhoneAuthVerificationMessage(FirebaseAuthException e) {
  return friendlyPhoneAuthMessage(e.code, e.message);
}

bool _looksLikeFirebaseGenericInternalFailure(String m) {
  final x = m.toLowerCase();
  return x.contains('an internal error has occurred') ||
      x.contains('print and inspect') ||
      x.contains('inspect the error details');
}

bool _messageImpliesBlockingFunction(String m) {
  final x = m.toLowerCase();
  return x.contains('blocking_function') ||
      x.contains('blocking function') ||
      x.contains('cloud function returned an error');
}

bool _messageImpliesMissingRecaptchaActivity(String m) {
  final x = m.toLowerCase();
  return x.contains('firebaseauthmissingactivityforrecaptchaexception') ||
      x.contains('missingactivityforrecaptcha') ||
      (x.contains('recaptcha') && x.contains('missing activity'));
}

String friendlyPhoneOtpSubmitMessage(FirebaseAuthException e) {
  switch (e.code) {
    case 'invalid-verification-code':
      return 'Incorrect code. Please check and try again.';
    case 'session-expired':
      return 'The OTP has expired. Please resend.';
    case 'invalid-verification-id':
      return 'Session expired. Please go back and resend.';
    case 'too-many-requests':
      return 'Too many attempts. Please try again later.';
    case 'no-current-user':
      return 'Session expired. Please start the sign-up flow again.';
    case 'credential-already-in-use':
      return 'This number is already on another account. Sign in with that account or use a different number.';
    case 'provider-already-linked':
      return 'This phone is already linked. Continue to the app or sign in again.';
    case 'phone-conflict':
      return 'This phone number is already linked to another GetEstimates account. Please use the original account or contact support.';
    default:
      return friendlyPhoneAuthMessage(e.code, e.message);
  }
}

String friendlyPhoneAuthMessage(String code, String? message) {
  final m = (message ?? '').toLowerCase();
  if (m.contains('app identifier') ||
      m.contains('play integrity') ||
      m.contains('recaptcha checks were unsuccessful') ||
      m.contains('missing a valid app identifier')) {
    return 'Phone verification could not confirm this app with Google. '
        'Your developer must add the SHA-256 fingerprint for this build, refresh '
        'google-services.json, and test on a supported device.';
  }

  if (m.contains('recaptcha sdk is not linked') ||
      code == 'recaptcha-sdk-not-linked') {
    return 'Phone sign-in needs the reCAPTCHA configuration for this device. '
        'Try updating the app, or reinstall from the latest build.';
  }

  if (m.contains('invalid recaptcha token') ||
      m.contains('invalid-recaptcha-token')) {
    return 'Phone verification could not verify this install with Google. '
        'Please try again in a few minutes or use another network.';
  }

  if (_messageImpliesMissingRecaptchaActivity(message ?? '')) {
    return 'Phone verification could not open the Android reCAPTCHA verification flow. '
        'Reopen the app and try again.';
  }

  if (_messageImpliesBlockingFunction(message ?? '')) {
    return 'This sign-in was blocked by server security rules. '
        'Contact support if you believe this is a mistake.';
  }

  if (code == 'internal-error' ||
      _looksLikeFirebaseGenericInternalFailure(message ?? '')) {
    return 'Phone verification failed due to a sign-in server error. '
        'Try again in a minute and make sure the app is up to date.';
  }

  switch (code) {
    case 'invalid-phone-number':
      return 'The phone number entered is invalid.';
    case 'too-many-requests':
      return 'Too many attempts. Please try again later.';
    case 'quota-exceeded':
      return 'SMS quota exceeded. Please try again later.';
    case 'network-request-failed':
      return 'No internet connection. Please check your network.';
    case 'missing-phone-number':
      return 'Please enter a phone number.';
    case 'operation-not-allowed':
      return 'Phone sign-in is not enabled for this app.';
    case 'app-not-authorized':
    case 'invalid-app-credential':
      return 'App not verified with Firebase. Add the required Android/iOS app credentials, then rebuild.';
    case 'captcha-check-failed':
      return 'Security check failed. Try again on a network without VPN, or update the app.';
    case 'missing-app-credential':
      return 'App credential missing. Ensure the Firebase config matches this build.';
    case 'user-disabled':
      return 'This account has been disabled.';
    default:
      if ((message ?? '').isNotEmpty &&
          !_looksLikeFirebaseGenericInternalFailure(message ?? '')) {
        final detail = message ?? '';
        final short = detail.length > 280
            ? '${detail.substring(0, 277)}...'
            : detail;
        return 'Something went wrong: $short';
      }
      return 'Something went wrong with phone sign-in ($code). Try again shortly or contact support.';
  }
}
