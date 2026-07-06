class PendingPhoneVerificationModel {
  const PendingPhoneVerificationModel({
    required this.phoneNumber,
    required this.flow,
    required this.fullName,
    required this.city,
    required this.startedAtMs,
    required this.allowProfileCompletion,
    required this.channel,
    required this.cooldownSeconds,
    required this.resendAttempt,
    required this.phoneFallbackUnlocked,
    this.sessionId,
    this.verificationId,
  });

  final String phoneNumber;
  final String flow;
  final String fullName;
  final String city;
  final int startedAtMs;
  final bool allowProfileCompletion;
  final String channel;
  final int cooldownSeconds;
  final int resendAttempt;
  final bool phoneFallbackUnlocked;
  final String? sessionId;
  final String? verificationId;
}
