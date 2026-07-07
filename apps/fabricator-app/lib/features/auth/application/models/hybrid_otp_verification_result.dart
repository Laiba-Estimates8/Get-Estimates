class HybridOtpVerificationResult {
  const HybridOtpVerificationResult({
    required this.phoneE164,
    required this.message,
    required this.status,
    this.customToken,
    this.uid,
  });

  final String? customToken;
  final String phoneE164;
  final String message;
  final String status;
  final String? uid;

  bool get hasCustomToken => customToken?.trim().isNotEmpty == true;

  bool get hadExistingAccount =>
      status == 'signin_success' || status == 'legacy_migration_completed';
}
