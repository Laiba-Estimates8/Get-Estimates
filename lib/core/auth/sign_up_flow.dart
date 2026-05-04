class SignUpFlow {
  SignUpFlow._();

  static final SignUpFlow instance = SignUpFlow._();

  UserRole? selectedRole;
  String? fullName;
  String? phone;

  void setRole(UserRole role) {
    selectedRole = role;
  }

  void setFullName(String name) {
    fullName = name.trim();
  }

  void setPhone(String phoneNumber) {
    phone = phoneNumber.trim();
  }

  void clear() {
    selectedRole = null;
    fullName = null;
    phone = null;
  }
}

enum UserRole { homeOwner, fabricator, architect }
