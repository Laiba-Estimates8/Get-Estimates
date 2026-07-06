class PendingPhoneVerification {
  const PendingPhoneVerification({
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

  bool get hasVerificationId => verificationId?.trim().isNotEmpty ?? false;
  bool get hasSessionId => sessionId?.trim().isNotEmpty ?? false;

  Map<String, dynamic> toRouteArguments() {
    return <String, dynamic>{
      'phoneNumber': phoneNumber,
      if (flow.isNotEmpty) 'flow': flow,
      if (fullName.isNotEmpty) 'fullName': fullName,
      if (city.isNotEmpty) 'city': city,
      if (allowProfileCompletion) 'allowProfileCompletion': true,
      'channel': channel,
      if (hasSessionId) 'sessionId': sessionId,
      'cooldownSeconds': cooldownSeconds,
      'resendAttempt': resendAttempt,
      if (phoneFallbackUnlocked) 'phoneFallbackUnlocked': true,
      if (hasVerificationId) 'verificationId': verificationId,
      'restoredPhoneAuth': true,
    };
  }
}
