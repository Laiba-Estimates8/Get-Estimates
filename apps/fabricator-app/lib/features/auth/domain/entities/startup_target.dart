enum StartupDestination { onboarding, homePreview, phoneEntry, otpVerification }

class StartupTarget {
  const StartupTarget({
    required this.destination,
    this.arguments,
    this.resumePendingIntent = false,
  });

  final StartupDestination destination;
  final Object? arguments;
  final bool resumePendingIntent;

  bool get isPhoneAuthRestore =>
      destination == StartupDestination.otpVerification ||
      destination == StartupDestination.phoneEntry;
}
