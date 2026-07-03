import 'dart:developer' as developer;

import 'package:app/core/utils/app_debug_log.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Redact phone number for logging (removes PII from logs).
/// Redacts middle digits while keeping format: +923***4567
String _redactPhoneNumber(String phone) {
  if (phone.isEmpty || phone.length < 6) return '***';
  // Keep first 3 chars and last 2 chars, replace middle with asterisks
  return phone.replaceRange(3, phone.length - 2, '*' * (phone.length - 5));
}

/// Redact email for logging (removes PII from logs).
String _redactEmail(String? email) {
  if (email == null || email.isEmpty) return '[email redacted]';
  if (!email.contains('@')) return '[invalid-email]';
  final parts = email.split('@');
  if (parts[0].length < 2) return '[email redacted]';
  // Show first letter and domain: a***@example.com
  return '${parts[0][0]}***@${parts[1]}';
}

/// Logs the exact string passed into [FirebaseAuth.verifyPhoneNumber] (diagnostics).
/// Valid E.164: `+[country][subscriber]` with digits only after `+` (e.g. +923001234567).
/// Phone number is redacted for PII protection: +923***4567
void logVerifyPhoneNumberRequest(String phase, String phoneNumber) {
  final trimmed = phoneNumber.trim();
  final redacted = _redactPhoneNumber(trimmed);
  final plausibleE164 = RegExp(r'^\+\d{8,15}$').hasMatch(trimmed);
  // App UI collects PK mobiles as ten national digits without leading 0 -> +923XXXXXXXXX.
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

/// Writes [FirebaseAuthException] details for Xcode / adb / DevTools consoles.
/// PII (email, phone) is redacted for privacy protection.
/// Call from every Phone Auth failure path ([verifyPhoneNumber] or credential/sign-in).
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

void logPhoneAuthFunctionsException(
  String phase,
  FirebaseFunctionsException e, {
  StackTrace? stackTrace,
}) {
  final buf = StringBuffer()
    ..writeln('[PhoneAuth][$phase] FirebaseFunctionsException')
    ..writeln('  code: ${e.code}')
    ..writeln('  message: ${e.message}')
    ..writeln('  details: ${e.details}')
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

void logPhoneAuthUnexpectedError(
  String phase,
  Object error, {
  StackTrace? stackTrace,
}) {
  appDebugLog(
    '[PhoneAuth][$phase] unexpected error '
    'type=${error.runtimeType} error=$error',
  );
  appDebugStack(
    label: '[PhoneAuth][$phase]',
    stackTrace: stackTrace ?? StackTrace.current,
    maxFrames: 25,
  );
}

/// User-facing copy for Firebase phone verification failures.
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

/// After entering the OTP: keep tight codes mapped; funnel the rest through [friendlyPhoneAuthMessage].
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
      return 'Session expired. Please restart the OTP flow and try again.';
    case 'credential-already-in-use':
      return 'This number is already on another account. Sign in with that account or use a different number.';
    case 'provider-already-linked':
      return 'This phone is already linked. Continue to the app or sign in again.';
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
        'Your developer must add the SHA-256 fingerprint for this build '
        '(Firebase Console -> Project settings -> Your Android app), use the '
        'Play App Signing certificate for Play installs, then refresh '
        'google-services.json. If you are testing: use flutter run '
        '(debug), or an emulator with the Google Play system image-not a '
        'plain "Google APIs" AVD.';
  }

  if (m.contains('recaptcha sdk is not linked') ||
      code == 'recaptcha-sdk-not-linked') {
    return 'Phone sign-in needs the reCAPTCHA configuration for this device. '
        'Try updating the app, or reinstall from the latest build. If the problem continues, contact support.';
  }

  if (m.contains('invalid recaptcha token') ||
      m.contains('invalid-recaptcha-token')) {
    return 'Phone verification could not verify this install with Google. '
        'If you installed from Play internal testing, your developer must add the '
        'Play App Signing SHA-1 and SHA-256 in Firebase (not only the upload key), '
        'link Play Integrity in Play Console, and keep App Check on Monitoring until OTP works. '
        'Then wait a few minutes and try again.';
  }

  if (_messageImpliesMissingRecaptchaActivity(message ?? '')) {
    return 'Phone verification could not open the Android reCAPTCHA verification flow. '
        'This usually means the app launch activity or reCAPTCHA return intent was not available at runtime. '
        'Reopen the app and try again. If the issue continues, verify that the Android app uses a live activity '
        'for phone auth and that reCAPTCHA fallback is configured correctly in Firebase.';
  }

  if (_messageImpliesBlockingFunction(message ?? '')) {
    return 'This sign-in was blocked by server security rules '
        '(for example Firebase Auth Blocking Functions). '
        'Contact support if you believe this is a mistake.';
  }

  if (code == 'internal-error' ||
      _looksLikeFirebaseGenericInternalFailure(message ?? '')) {
    return 'Phone verification failed due to a sign-in server error '
            '(sometimes reCAPTCHA, network, or a temporary Firebase outage). '
            'Try again in a minute, switch Wi-Fi/mobile data, update the app, '
            'and ensure SMS sign-in stays enabled for this app in Firebase. '
            '${kDebugMode ? 'Developer: see console logs tagged PhoneAuth.' : ''}'
        .trim();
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
      return 'Phone sign-in is not enabled. Enable it in Firebase Console -> Authentication -> Sign-in method.';
    case 'app-not-authorized':
    case 'invalid-app-credential':
      return 'App not verified with Firebase. Add your release and debug SHA-256 keys in Firebase Console, then rebuild.';
    case 'captcha-check-failed':
      return 'Security check failed. Try again on a network without VPN, or update the app.';
    case 'missing-app-credential':
      return 'App credential missing. Ensure google-services.json matches this package and signing key.';
    case 'user-disabled':
      return 'This account has been disabled.';
    default:
      if ((message ?? '').isNotEmpty &&
          !_looksLikeFirebaseGenericInternalFailure(message!)) {
        final detail = message;
        final short = detail.length > 280
            ? '${detail.substring(0, 277)}...'
            : detail;
        return 'Something went wrong: $short';
      }
      final detail = message != null && message.isNotEmpty ? message : code;
      return 'Something went wrong with phone sign-in ($code). '
          'Try again shortly or contact support.${kDebugMode ? ' Detail: $detail' : ''}';
  }
}
