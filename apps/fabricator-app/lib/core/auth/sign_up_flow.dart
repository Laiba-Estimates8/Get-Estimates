class SignUpFlow {
  SignUpFlow._();

  static final SignUpFlow instance = SignUpFlow._();

  UserRole? selectedRole;
  String? fullName;
  String? city;
  String? phoneNumber;
  String? password;
  Map<String, String>? fabricatorVerificationRequest;
  bool isAwaitingFabricatorApproval = false;

  void setRole(UserRole role) {
    selectedRole = role;
  }

  void setFullName(String name) {
    fullName = name.trim();
  }

  void setCity(String? value) {
    city = value?.trim();
  }

  void setPhoneNumber(String number) {
    phoneNumber = number.trim();
  }

  void setPassword(String passwordValue) {
    password = passwordValue;
  }

  void submitFabricatorVerification({
    required String companyName,
    required String companyPersonName,
    required String ntnNumber,
    required String fabricatedWorkCategoryCode,
    required String contactPersonName,
    required String contactPersonMobile,
    required String businessLocation,
    required String companyLicenseLabel,
  }) {
    fabricatorVerificationRequest = <String, String>{
      'companyName': companyName.trim(),
      'companyPersonName': companyPersonName.trim(),
      'ntnNumber': ntnNumber.trim(),
      'fabricatedWorkCategoryCode': fabricatedWorkCategoryCode.trim(),
      'workCategoryCode': fabricatedWorkCategoryCode.trim(),
      'contactPersonName': contactPersonName.trim(),
      'contactPersonMobile': contactPersonMobile.trim(),
      'businessLocation': businessLocation.trim(),
      'companyLicenseLabel': companyLicenseLabel.trim(),
    };
    isAwaitingFabricatorApproval = true;
  }

  void markFabricatorApproved() {
    isAwaitingFabricatorApproval = false;
  }

  void clear() {
    selectedRole = null;
    fullName = null;
    city = null;
    phoneNumber = null;
    password = null;
    fabricatorVerificationRequest = null;
    isAwaitingFabricatorApproval = false;
  }
}

enum UserRole { fabricator, architect }
