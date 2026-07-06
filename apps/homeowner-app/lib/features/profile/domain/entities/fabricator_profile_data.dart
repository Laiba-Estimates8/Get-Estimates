class FabricatorProfileData {
  const FabricatorProfileData({
    required this.name,
    required this.company,
    required this.role,
    required this.city,
    required this.phone,
    required this.email,
    required this.about,
    required this.avatarUrl,
    required this.ratingValue,
    required this.jobsValue,
    required this.productsValue,
    required this.totalViewsValue,
  });

  final String name;
  final String company;
  final String role;
  final String city;
  final String phone;
  final String email;
  final String about;
  final String avatarUrl;
  final double ratingValue;
  final int jobsValue;
  final int productsValue;
  final int totalViewsValue;
}
