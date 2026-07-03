class AuthSignUpDraft {
  const AuthSignUpDraft({
    this.role = AuthUserRole.fabricator,
    this.fullName = '',
    this.city = '',
    this.phoneNumber = '',
    this.password = '',
  });

  final AuthUserRole role;
  final String fullName;
  final String city;
  final String phoneNumber;
  final String password;

  bool get hasFullName => fullName.trim().isNotEmpty;

  AuthSignUpDraft copyWith({
    AuthUserRole? role,
    String? fullName,
    String? city,
    String? phoneNumber,
    String? password,
  }) {
    return AuthSignUpDraft(
      role: role ?? this.role,
      fullName: fullName ?? this.fullName,
      city: city ?? this.city,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      password: password ?? this.password,
    );
  }
}

enum AuthUserRole { fabricator, architect }
