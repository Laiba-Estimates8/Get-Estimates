class SignUpFlow {
  SignUpFlow._();

  static final SignUpFlow instance = SignUpFlow._();

  UserRole? selectedRole;
  String? fullName;

  void setRole(UserRole role) {
    selectedRole = role;
  }

  void setFullName(String name) {
    fullName = name.trim();
  }

  void clear() {
    selectedRole = null;
    fullName = null;
  }
}

enum UserRole { homeOwner, fabricator, architect }
