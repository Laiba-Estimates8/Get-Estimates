import 'package:app/core/logging/homeowner_logger.dart';
import 'package:flutter/foundation.dart';

void logVerifyPhoneNumberRequest(String phase, String phoneNumber) {
  final trimmed = phoneNumber.trim();
  final plausibleE164 = RegExp(r'^\+\d{8,15}$').hasMatch(trimmed);
  final pakistanUiPattern = RegExp(r'^\+923\d{9}$').hasMatch(trimmed);
  HomeownerLogger.info('auth_phone_verification_request', {
    'feature': 'auth',
    'route': phase,
    'phone': HomeownerLogger.redactPhone(trimmed),
    'phoneLength': trimmed.length,
    'e164ShapeOk': plausibleE164,
    'pkUiTenDigitPattern': pakistanUiPattern,
    'debugMode': kDebugMode,
    'traceId': HomeownerLogger.ensureTraceId('auth'),
  });
}

Map<String, Object?> _baseAuthFields({
  required String phase,
  String? flow,
  String? phoneNumber,
}) {
  return <String, Object?>{
    'feature': 'auth',
    'route': phase,
    'flow': flow,
    'phone': phoneNumber == null
        ? null
        : HomeownerLogger.redactPhone(phoneNumber.trim()),
    'debugMode': kDebugMode,
    'traceId': HomeownerLogger.ensureTraceId('auth'),
  };
}

String? _readCurrentUserUid(Object? currentUser) {
  final dynamic user = currentUser;
  try {
    return user?.uid?.toString();
  } catch (_) {
    return null;
  }
}

List<String> _readProviderIds(Object? currentUser) {
  final dynamic user = currentUser;
  try {
    final values = user?.providerData;
    if (values is Iterable) {
      return values
          .map((x) {
            try {
              return x.providerId?.toString();
            } catch (_) {
              return null;
            }
          })
          .whereType<String>()
          .toList();
    }
  } catch (_) {}
  return const <String>[];
}

void _logAuthError(
  String event, {
  required String phase,
  required Object error,
  StackTrace? stackTrace,
  String? flow,
  String? phoneNumber,
  Map<String, Object?> fields = const <String, Object?>{},
}) {
  HomeownerLogger.error(
    event,
    {
      ..._baseAuthFields(
        phase: phase,
        flow: flow,
        phoneNumber: phoneNumber,
      ),
      'errorType': error.runtimeType.toString(),
      ...fields,
    },
    error: error,
    stackTrace: stackTrace ?? StackTrace.current,
  );
}

void logPhoneAuthAttemptContext({
  required String phase,
  required String phoneNumber,
  String? flow,
  Object? currentUser,
  int? forceResendingToken,
}) {
  final providerIds = _readProviderIds(currentUser);
  HomeownerLogger.info('auth_phone_attempt_context', {
    ..._baseAuthFields(
      phase: phase,
      flow: flow,
      phoneNumber: phoneNumber,
    ),
    'platform': defaultTargetPlatform.name,
    'currentUserPresent': currentUser != null,
    'currentUserUid': _readCurrentUserUid(currentUser),
    'currentUserProviders': providerIds,
    'forceResendingTokenPresent': forceResendingToken != null,
  });
}

void logPhoneAuthCallback(
  String phase, {
  int? elapsedMs,
  String? verificationId,
  int? resendToken,
}) {
  HomeownerLogger.info('auth_phone_callback', {
    'feature': 'auth',
    'route': phase,
    'elapsedMs': elapsedMs ?? -1,
    'verificationIdLength': verificationId?.length ?? -1,
    'resendTokenPresent': resendToken != null,
    'traceId': HomeownerLogger.ensureTraceId('auth'),
  });
}

void logPhoneAuthException(String phase, Object e, {StackTrace? stackTrace}) {
  final details = PhoneAuthErrorDetails.from(e);
  _logAuthError(
    'auth_phone_firebase_auth_exception',
    phase: phase,
    error: e,
    stackTrace: stackTrace,
    phoneNumber: details.phoneNumber,
    fields: {
      'plugin': details.plugin,
      'errorCode': details.code,
      'message': details.message,
      'email': HomeownerLogger.redactEmail(details.email),
      'tenantId': details.tenantId,
    },
  );
}

void logPhoneAuthFunctionsException(
  String phase,
  Object e, {
  StackTrace? stackTrace,
}) {
  final details = PhoneAuthErrorDetails.from(e);
  _logAuthError(
    'auth_phone_functions_exception',
    phase: phase,
    error: e,
    stackTrace: stackTrace,
    fields: {
      'errorCode': details.code,
      'message': details.message,
      'details': '${details.details ?? ''}',
    },
  );
}

void logPhoneAuthUnexpectedError(
  String phase,
  Object error, {
  StackTrace? stackTrace,
}) {
  _logAuthError(
    'auth_phone_unexpected_error',
    phase: phase,
    error: error,
    stackTrace: stackTrace,
    fields: {
      'message': '$error',
    },
  );
}

String friendlyPhoneAuthVerificationMessage(Object e) {
  final details = PhoneAuthErrorDetails.from(e);
  return friendlyPhoneAuthMessage(details.code, details.message);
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

String friendlyPhoneOtpSubmitMessage(Object e) {
  final details = PhoneAuthErrorDetails.from(e);
  switch (details.code) {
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
      return friendlyPhoneAuthMessage(details.code, details.message);
  }
}

bool isFirebaseAuthException(Object error) {
  return error.runtimeType.toString().contains('FirebaseAuthException');
}

bool isFirebaseFunctionsException(Object error) {
  return error.runtimeType.toString().contains('FirebaseFunctionsException');
}

class PhoneAuthErrorDetails {
  const PhoneAuthErrorDetails({
    required this.code,
    this.message,
    this.plugin,
    this.email,
    this.phoneNumber,
    this.tenantId,
    this.details,
  });

  final String code;
  final String? message;
  final String? plugin;
  final String? email;
  final String? phoneNumber;
  final String? tenantId;
  final Object? details;

  static PhoneAuthErrorDetails from(Object error) {
    final dynamic e = error;
    String? readString(String name) {
      try {
        final value = switch (name) {
          'code' => e.code,
          'message' => e.message,
          'plugin' => e.plugin,
          'email' => e.email,
          'phoneNumber' => e.phoneNumber,
          'tenantId' => e.tenantId,
          _ => null,
        };
        return value is String ? value : value?.toString();
      } catch (_) {
        return null;
      }
    }

    Object? readDetails() {
      try {
        return e.details;
      } catch (_) {
        return null;
      }
    }

    return PhoneAuthErrorDetails(
      code: readString('code') ?? error.runtimeType.toString(),
      message: readString('message') ?? error.toString(),
      plugin: readString('plugin'),
      email: readString('email'),
      phoneNumber: readString('phoneNumber'),
      tenantId: readString('tenantId'),
      details: readDetails(),
    );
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
