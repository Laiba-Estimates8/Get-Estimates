class SignUpFlow {
  SignUpFlow._();

  static final SignUpFlow instance = SignUpFlow._();

  UserRole? selectedRole;
  String? fullName;

  /// In-memory only until registration finishes — used to create Firebase user.
  String? signUpPassword;
  String? signUpPhoneDigits;

  void setRole(UserRole role) {
    selectedRole = role;
  }

  void setFullName(String name) {
    fullName = name.trim();
  }

  void setSignUpPassword(String password) {
    signUpPassword = password;
  }

  void setSignUpPhoneDigits(String rawPhone) {
    signUpPhoneDigits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
  }

  void clearSignUpCredentials() {
    signUpPassword = null;
    signUpPhoneDigits = null;
  }

  void clear() {
    selectedRole = null;
    fullName = null;
    clearSignUpCredentials();
  }
}

enum UserRole { homeOwner, fabricator, architect }
