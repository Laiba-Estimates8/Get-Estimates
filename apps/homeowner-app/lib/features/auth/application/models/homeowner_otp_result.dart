import 'package:app/core/auth/otp_auth_resolution.dart';
import 'package:app/features/auth/application/models/homeowner_auth_navigation_target.dart';

class HomeownerOtpResult {
  const HomeownerOtpResult({
    required this.message,
    this.navigation,
    this.resolution,
  });

  final String message;
  final HomeownerAuthNavigationTarget? navigation;
  final OtpAuthResolution? resolution;
}
