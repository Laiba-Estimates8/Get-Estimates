class OtpVerificationRouteContext {
  const OtpVerificationRouteContext({
    this.verificationId,
    this.sessionId,
    this.phoneNumber = '',
    this.flow = 'phone-signup',
    this.fullName = '',
    this.channel = 'whatsapp',
    this.cooldownSeconds = 60,
    this.phoneFallbackUnlocked = false,
    this.restoredPending = false,
  });

  final String? verificationId;
  final String? sessionId;
  final String phoneNumber;
  final String flow;
  final String fullName;
  final String channel;
  final int cooldownSeconds;
  final bool phoneFallbackUnlocked;
  final bool restoredPending;
}
