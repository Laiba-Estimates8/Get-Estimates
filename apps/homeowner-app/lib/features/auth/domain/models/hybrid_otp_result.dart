import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';

class HybridOtpRequestResult {
  const HybridOtpRequestResult({
    required this.channel,
    required this.cooldownSeconds,
    required this.resendAttempt,
    required this.message,
    this.sessionId,
  });

  final String channel;
  final int cooldownSeconds;
  final int resendAttempt;
  final String message;
  final String? sessionId;

  bool get isWhatsapp => channel == 'whatsapp';
  bool get isPhone => channel == 'phone';
}

class HybridOtpVerificationResult {
  const HybridOtpVerificationResult({
    required this.phoneE164,
    required this.message,
    this.customToken,
    this.resolution,
  });

  final String? customToken;
  final String phoneE164;
  final String message;
  final OtpAuthResolution? resolution;

  bool get hasCustomToken => customToken?.trim().isNotEmpty == true;
}
