import 'package:app/core/navigation/route_args.dart';
import 'package:app/features/auth/application/models/phone_entry_route_context.dart';

class ResolvePhoneEntryRouteContextUseCase {
  PhoneEntryRouteContext call(Object? rawArgs) {
    final args = RouteArgs.fromObject(rawArgs);
    final flow = RouteArgs.string(args, 'flow')?.trim();
    return PhoneEntryRouteContext(
      flowKind: flow != null && flow.isNotEmpty ? flow : 'phone-signup',
      restoredPendingPhoneAuth:
          RouteArgs.boolValue(args, 'restoredPhoneAuth') == true,
      phoneNumber: RouteArgs.string(args, 'phoneNumber') ?? '',
    );
  }
}
