class SignUpFlow {
  SignUpFlow._();

  static final SignUpFlow instance = SignUpFlow._();

  UserRole? selectedRole;
  String? fullName;
  String? city;
  String? phone;

  void setRole(UserRole role) {
    selectedRole = role;
  }

  void setFullName(String name) {
    fullName = name.trim();
  }

  void setCity(String cityName) {
    city = cityName.trim();
  }

  void setPhone(String phoneNumber) {
    phone = phoneNumber.trim();
  }

  void clear() {
    selectedRole = null;
    fullName = null;
    city = null;
    phone = null;
  }
}

enum UserRole { homeOwner, fabricator, architect }
