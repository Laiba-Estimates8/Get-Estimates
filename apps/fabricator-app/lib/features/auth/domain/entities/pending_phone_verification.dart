class PendingPhoneVerification {
  const PendingPhoneVerification({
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

  bool get hasVerificationId => verificationId?.trim().isNotEmpty ?? false;

  Map<String, dynamic> toRouteArguments() {
    return <String, dynamic>{
      'phoneNumber': phoneNumber,
      if (flow.isNotEmpty) 'flow': flow,
      if (fullName.isNotEmpty) 'fullName': fullName,
      if (city.isNotEmpty) 'city': city,
      if (allowProfileCompletion) 'allowProfileCompletion': true,
      if (hasVerificationId) 'verificationId': verificationId,
      'restoredPhoneAuth': true,
    };
  }
}
