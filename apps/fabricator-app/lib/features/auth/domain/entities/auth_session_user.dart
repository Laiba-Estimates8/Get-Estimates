class AuthSessionUser {
  const AuthSessionUser({required this.uid, this.providerIds = const []});

  final String uid;
  final List<String> providerIds;
}
