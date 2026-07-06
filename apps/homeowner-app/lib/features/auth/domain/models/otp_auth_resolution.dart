import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';

enum OtpAuthResolutionStatus {
  signupCreated,
  signupPhoneExists,
  signinSuccess,
  signinNoAccount,
  legacyMigrationRequired,
  legacyMigrationCompleted,
  phoneConflict,
}

OtpAuthResolutionStatus parseOtpAuthResolutionStatus(String raw) {
  return switch (raw.trim()) {
    'signup_created' => OtpAuthResolutionStatus.signupCreated,
    'signup_phone_exists' => OtpAuthResolutionStatus.signupPhoneExists,
    'signin_success' => OtpAuthResolutionStatus.signinSuccess,
    'signin_no_account' => OtpAuthResolutionStatus.signinNoAccount,
    'legacy_migration_required' =>
      OtpAuthResolutionStatus.legacyMigrationRequired,
    'legacy_migration_completed' =>
      OtpAuthResolutionStatus.legacyMigrationCompleted,
    'phone_conflict' => OtpAuthResolutionStatus.phoneConflict,
    _ => throw ArgumentError.value(raw, 'raw', 'Unknown OTP auth status'),
  };
}

class OtpSignupDraft {
  const OtpSignupDraft({required this.fullName, required this.city});

  final String fullName;
  final String city;

  Map<String, Object?> toMap() => {
    'fullName': fullName.trim(),
    'city': city.trim(),
  };
}

class OtpAuthResolution {
  const OtpAuthResolution({
    required this.status,
    required this.phoneE164,
    this.uid,
    this.customToken,
    this.message,
  });

  final OtpAuthResolutionStatus status;
  final String phoneE164;
  final String? uid;
  final String? customToken;
  final String? message;

  bool get requiresCustomToken =>
      status == OtpAuthResolutionStatus.legacyMigrationCompleted &&
      customToken != null &&
      customToken!.isNotEmpty;

  bool get isSuccess =>
      status == OtpAuthResolutionStatus.signupCreated ||
      status == OtpAuthResolutionStatus.signinSuccess ||
      status == OtpAuthResolutionStatus.legacyMigrationCompleted;
}

class OtpAuthFinalizeRequest {
  const OtpAuthFinalizeRequest({
    required this.flow,
    required this.phoneE164,
    this.signupDraft,
    this.allowProfileCompletion = false,
  });

  final HomeownerOtpAuthFlow flow;
  final String phoneE164;
  final OtpSignupDraft? signupDraft;
  final bool allowProfileCompletion;

  Map<String, Object?> toMap() => {
    'flow': flow.value,
    'phoneE164': phoneE164,
    'requestedRole': 'homeOwner',
    if (signupDraft != null) 'profileDraft': signupDraft!.toMap(),
    if (allowProfileCompletion) 'allowProfileCompletion': true,
  };
}
