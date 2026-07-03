class PendingPhoneVerification {
  const PendingPhoneVerification({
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

  bool get hasVerificationId => verificationId?.trim().isNotEmpty ?? false;

  Map<String, dynamic> toRouteArguments() {
    return <String, dynamic>{
      'phoneNumber': phoneNumber,
      if (flow.isNotEmpty) 'flow': flow,
      if (fullName.isNotEmpty) 'fullName': fullName,
      if (hasVerificationId) 'verificationId': verificationId,
      'restoredPhoneAuth': true,
    };
  }
}
