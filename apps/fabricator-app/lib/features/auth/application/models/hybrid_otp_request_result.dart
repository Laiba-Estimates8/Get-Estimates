class HybridOtpRequestResult {
  const HybridOtpRequestResult({
    required this.channel,
    required this.cooldownSeconds,
    required this.resendAttempt,
    required this.message,
    this.sessionId,
  });

  final String channel;
  final int cooldownSeconds;
  final int resendAttempt;
  final String message;
  final String? sessionId;

  bool get isWhatsapp => channel == 'whatsapp';
  bool get isPhone => channel == 'phone';
}
