class OtpVerificationRouteContext {
  const OtpVerificationRouteContext({
    this.verificationId,
    this.phoneNumber = '',
    this.flow = 'phone-signup',
    this.fullName = '',
  });

  final String? verificationId;
  final String phoneNumber;
  final String flow;
  final String fullName;
}
