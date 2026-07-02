class StartupTarget {
  const StartupTarget({required this.route, this.arguments});

  final String route;
  final Object? arguments;

  bool get isPhoneAuthRestore =>
      route == '/login-signup-5-otp-verification' ||
      route == '/login-signup-4-phone-number';
}
