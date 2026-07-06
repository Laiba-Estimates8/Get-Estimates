import 'package:app/features/auth/application/models/homeowner_auth_navigation_target.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';

class HomeownerPhoneEntryResult {
  const HomeownerPhoneEntryResult({
    required this.message,
    this.navigation,
    this.resolution,
  });

  final String message;
  final HomeownerAuthNavigationTarget? navigation;
  final OtpAuthResolution? resolution;
}
