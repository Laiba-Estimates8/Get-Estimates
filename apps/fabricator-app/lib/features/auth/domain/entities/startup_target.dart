enum StartupDestination {
  onboarding,
  roleSelection,
  homePreview,
  phoneEntry,
  otpVerification,
}

String? normalizeStartupAuthRole(String? role) {
  return switch (role?.trim().toLowerCase()) {
    'fabricator' => 'fabricator',
    'architect' => 'architect',
    _ => null,
  };
}

StartupDestination signedOutStartupDestinationForRole(String? role) {
  return normalizeStartupAuthRole(role) == null
      ? StartupDestination.roleSelection
      : StartupDestination.homePreview;
}

StartupDestination resolveSignedOutStartupDestination({
  required bool hasSeenOnboarding,
  required bool hasAuthenticatedAccount,
  required String? role,
}) {
  if (!hasSeenOnboarding || !hasAuthenticatedAccount) {
    return StartupDestination.onboarding;
  }
  return signedOutStartupDestinationForRole(role);
}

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
