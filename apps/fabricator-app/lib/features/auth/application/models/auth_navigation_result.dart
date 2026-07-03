class AuthNavigationResult {
  const AuthNavigationResult({
    required this.routeName,
    this.arguments,
    this.requiresGuestProfileCompletion = false,
  });

  final String routeName;
  final Map<String, dynamic>? arguments;
  final bool requiresGuestProfileCompletion;
}
