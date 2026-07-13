class FabricatorProfileRemoteModel {
  const FabricatorProfileRemoteModel({
    required this.userId,
    required this.fullName,
    required this.phoneNumber,
    required this.email,
    required this.about,
    required this.workCategoryCode,
    required this.workCategoryLabel,
    required this.hasPasswordProvider,
    required this.city,
    required this.profileImageUrl,
  });

  final String userId;
  final String fullName;
  final String phoneNumber;
  final String email;
  final String about;
  final String workCategoryCode;
  final String workCategoryLabel;
  final bool hasPasswordProvider;
  final String city;
  final String profileImageUrl;
}
