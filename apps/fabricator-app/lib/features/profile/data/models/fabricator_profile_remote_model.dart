class FabricatorProfileRemoteModel {
  const FabricatorProfileRemoteModel({
    required this.userId,
    required this.fullName,
    required this.phoneNumber,
    required this.email,
    required this.about,
    required this.hasPasswordProvider,
  });

  final String userId;
  final String fullName;
  final String phoneNumber;
  final String email;
  final String about;
  final bool hasPasswordProvider;
}
