import 'package:app/core/navigation/route_args.dart';
import 'package:app/features/auth/application/models/otp_verification_route_context.dart';

class ResolveOtpVerificationRouteContextUseCase {
  OtpVerificationRouteContext call(Object? rawArgs) {
    final args = RouteArgs.fromObject(rawArgs);
    final flow = RouteArgs.string(args, 'flow')?.trim();
    final fullName = RouteArgs.string(args, 'fullName')?.trim();
    return OtpVerificationRouteContext(
      verificationId: RouteArgs.string(args, 'verificationId'),
      phoneNumber: RouteArgs.string(args, 'phoneNumber') ?? '',
      flow: flow != null && flow.isNotEmpty ? flow : 'phone-signup',
      fullName: fullName ?? '',
    );
  }
}
