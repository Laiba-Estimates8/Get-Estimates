class PendingPhoneVerificationModel {
  const PendingPhoneVerificationModel({
    required this.phoneNumber,
    required this.flow,
    required this.fullName,
    required this.startedAtMs,
    this.verificationId,
  });

  final String phoneNumber;
  final String flow;
  final String fullName;
  final int startedAtMs;
  final String? verificationId;
}
