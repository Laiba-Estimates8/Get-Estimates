class AuthSignUpDraftModel {
  const AuthSignUpDraftModel({
    required this.role,
    required this.fullName,
    required this.city,
    required this.phoneNumber,
    required this.password,
  });

  final String role;
  final String fullName;
  final String city;
  final String phoneNumber;
  final String password;
}
