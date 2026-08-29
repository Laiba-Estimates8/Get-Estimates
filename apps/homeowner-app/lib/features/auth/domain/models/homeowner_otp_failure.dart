enum HomeownerOtpFailureReason {
  appCheckRejected,
  network,
  whatsappDelivery,
  invalidPhone,
  otpExpired,
  invalidOtp,
  rateLimited,
  serverConfiguration,
  unknown,
}

class HomeownerOtpException implements Exception {
  const HomeownerOtpException({required this.reason, this.code, this.cause});

  final HomeownerOtpFailureReason reason;
  final String? code;
  final Object? cause;

  @override
  String toString() => 'HomeownerOtpException(${reason.name})';
}
