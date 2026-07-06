import 'package:app/core/navigation/route_args.dart';
import 'package:app/features/auth/application/models/otp_verification_route_context.dart';

class ResolveOtpVerificationRouteContextUseCase {
  OtpVerificationRouteContext call(Object? rawArgs) {
    final args = RouteArgs.fromObject(rawArgs);
    final flow = RouteArgs.string(args, 'flow')?.trim();
    final fullName = RouteArgs.string(args, 'fullName')?.trim();
    final channel = RouteArgs.string(args, 'channel')?.trim();
    final cooldownSeconds = RouteArgs.intValue(args, 'cooldownSeconds');
    return OtpVerificationRouteContext(
      verificationId: RouteArgs.string(args, 'verificationId'),
      sessionId: RouteArgs.string(args, 'sessionId'),
      phoneNumber: RouteArgs.string(args, 'phoneNumber') ?? '',
      flow: flow != null && flow.isNotEmpty ? flow : 'phone-signup',
      fullName: fullName ?? '',
      channel: channel != null && channel.isNotEmpty ? channel : 'phone',
      cooldownSeconds: cooldownSeconds != null && cooldownSeconds > 0
          ? cooldownSeconds
          : 60,
      phoneFallbackUnlocked:
          RouteArgs.boolValue(args, 'phoneFallbackUnlocked') ?? false,
    );
  }
}
