import 'package:app/features/auth/application/models/auth_navigation_result.dart';

class PhoneVerificationFlowResult {
  const PhoneVerificationFlowResult({
    required this.message,
    required this.navigation,
  });

  final String message;
  final AuthNavigationResult navigation;
}
