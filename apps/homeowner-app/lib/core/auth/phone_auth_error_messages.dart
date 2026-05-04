import 'package:firebase_auth/firebase_auth.dart';

/// User-facing copy for Firebase phone verification failures.
String friendlyPhoneAuthVerificationMessage(FirebaseAuthException e) {
  return friendlyPhoneAuthMessage(e.code, e.message);
}

String friendlyPhoneAuthMessage(String code, String? message) {
  final m = (message ?? '').toLowerCase();
  if (m.contains('app identifier') ||
      m.contains('play integrity') ||
      m.contains('recaptcha checks were unsuccessful') ||
      m.contains('missing a valid app identifier')) {
    return 'Phone verification could not confirm this app with Google. '
        'Your developer must add the SHA-256 fingerprint for this build '
        '(Firebase Console → Project settings → Your Android app), use the '
        'Play App Signing certificate for release builds, then refresh '
        'google-services.json. If you are testing, use a debug build or a '
        'device with Google Play services.';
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
      return 'Phone sign-in is not enabled. Enable it in Firebase Console → Authentication → Sign-in method.';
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
      final detail = message != null && message.isNotEmpty ? message : code;
      return 'Error: $detail';
  }
}
