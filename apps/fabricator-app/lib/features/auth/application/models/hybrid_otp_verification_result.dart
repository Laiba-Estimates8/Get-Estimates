class HybridOtpVerificationResult {
  const HybridOtpVerificationResult({
    required this.customToken,
    required this.phoneE164,
    required this.message,
  });

  final String customToken;
  final String phoneE164;
  final String message;
}
