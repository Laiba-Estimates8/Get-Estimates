class PendingPhoneVerificationModel {
  const PendingPhoneVerificationModel({
    required this.phoneNumber,
    required this.flow,
    required this.fullName,
    required this.city,
    required this.startedAtMs,
    required this.allowProfileCompletion,
    this.verificationId,
  });

  final String phoneNumber;
  final String flow;
  final String fullName;
  final String city;
  final int startedAtMs;
  final bool allowProfileCompletion;
  final String? verificationId;
}
