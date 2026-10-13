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

  factory HomeownerOtpException.phone({required String code, Object? cause}) =>
      HomeownerOtpException(
        code: code,
        cause: cause,
        reason: switch (code) {
          'invalid-phone-number' => HomeownerOtpFailureReason.invalidPhone,
          'invalid-verification-code' => HomeownerOtpFailureReason.invalidOtp,
          'session-expired' ||
          'invalid-verification-id' => HomeownerOtpFailureReason.otpExpired,
          'too-many-requests' ||
          'quota-exceeded' => HomeownerOtpFailureReason.rateLimited,
          'network-request-failed' => HomeownerOtpFailureReason.network,
          'operation-not-allowed' ||
          'app-not-authorized' ||
          'invalid-app-credential' ||
          'missing-client-identifier' =>
            HomeownerOtpFailureReason.serverConfiguration,
          _ => HomeownerOtpFailureReason.unknown,
        },
      );

  final HomeownerOtpFailureReason reason;
  final String? code;
  final Object? cause;

  @override
  String toString() => 'HomeownerOtpException(${reason.name})';
}
