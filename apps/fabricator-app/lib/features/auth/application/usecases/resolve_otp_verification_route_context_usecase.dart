import 'package:app/core/navigation/route_args.dart';
import 'package:app/features/auth/application/models/otp_verification_route_context.dart';

class ResolveOtpVerificationRouteContextUseCase {
  OtpVerificationRouteContext call(Object? rawArgs) {
    final args = RouteArgs.fromObject(rawArgs);
    final flow = RouteArgs.string(args, 'flow')?.trim();
    final fullName = RouteArgs.string(args, 'fullName')?.trim();
    final cooldownSeconds = RouteArgs.intValue(args, 'cooldownSeconds');
    return OtpVerificationRouteContext(
      verificationId: RouteArgs.string(args, 'verificationId'),
      sessionId: RouteArgs.string(args, 'sessionId'),
      phoneNumber: RouteArgs.string(args, 'phoneNumber') ?? '',
      flow: flow != null && flow.isNotEmpty ? flow : 'phone-signup',
      fullName: fullName ?? '',
      // Old links may still contain `channel: phone`. Never resume those as
      // Firebase Phone Auth; all new and restored OTP sessions are WhatsApp.
      channel: 'whatsapp',
      cooldownSeconds: cooldownSeconds != null && cooldownSeconds > 0
          ? cooldownSeconds
          : 60,
      phoneFallbackUnlocked: false,
      restoredPending: RouteArgs.boolValue(args, 'restoredPending') ?? false,
    );
  }
}
