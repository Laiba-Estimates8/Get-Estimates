import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';

String friendlyOtpResolutionMessage(OtpAuthResolution resolution) {
  return resolution.message?.trim().isNotEmpty == true
      ? resolution.message!.trim()
      : switch (resolution.status) {
          OtpAuthResolutionStatus.signupCreated => 'Your account is ready.',
          OtpAuthResolutionStatus.signupPhoneExists =>
            'An account already exists for this phone number. Please sign in instead.',
          OtpAuthResolutionStatus.signinSuccess => 'Welcome back.',
          OtpAuthResolutionStatus.signinNoAccount =>
            'No account exists for this phone number yet. Please sign up first.',
          OtpAuthResolutionStatus.legacyMigrationRequired =>
            'We need a little more help to migrate this older account. Please contact support.',
          OtpAuthResolutionStatus.legacyMigrationCompleted =>
            'We found your existing account and signed you in.',
          OtpAuthResolutionStatus.phoneConflict =>
            'This phone number is linked to multiple accounts. Please contact support.',
        };
}
