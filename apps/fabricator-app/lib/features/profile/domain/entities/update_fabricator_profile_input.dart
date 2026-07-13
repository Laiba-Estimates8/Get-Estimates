class UpdateFabricatorProfileInput {
  const UpdateFabricatorProfileInput({
    required this.fullName,
    required this.phoneNumber,
    required this.email,
    required this.about,
    required this.currentPassword,
    required this.newPassword,
    required this.confirmPassword,
    this.profileImagePath,
  });

  final String fullName;
  final String phoneNumber;
  final String email;
  final String about;
  final String currentPassword;
  final String newPassword;
  final String confirmPassword;
  final String? profileImagePath;

  bool get wantsPasswordChange =>
      newPassword.trim().isNotEmpty || confirmPassword.trim().isNotEmpty;
}
