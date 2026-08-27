enum OtpAuthFailureReason {
  appCheckRejected,
  network,
  whatsappDelivery,
  invalidPhone,
  otpExpired,
  invalidOtp,
  rateLimited,
  sessionExpired,
  serverConfiguration,
  unknown,
}

class OtpAuthException implements Exception {
  const OtpAuthException({required this.reason, this.code, this.cause});

  final OtpAuthFailureReason reason;
  final String? code;
  final Object? cause;

  bool get isRetryable => switch (reason) {
    OtpAuthFailureReason.appCheckRejected ||
    OtpAuthFailureReason.network ||
    OtpAuthFailureReason.whatsappDelivery ||
    OtpAuthFailureReason.rateLimited => true,
    _ => false,
  };

  @override
  String toString() => 'OtpAuthException(${reason.name})';
}
