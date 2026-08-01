class UpdateFabricatorProfileInput {
  const UpdateFabricatorProfileInput({
    required this.fullName,
    required this.phoneNumber,
    required this.email,
    required this.about,
    required this.city,
    required this.currentPassword,
    required this.newPassword,
    required this.confirmPassword,
    this.profileImagePath,
    this.removeProfileImage = false,
  });

  final String fullName;
  final String phoneNumber;
  final String email;
  final String about;
  final String city;
  final String currentPassword;
  final String newPassword;
  final String confirmPassword;
  final String? profileImagePath;
  final bool removeProfileImage;

  bool get wantsPasswordChange =>
      newPassword.trim().isNotEmpty || confirmPassword.trim().isNotEmpty;
}
