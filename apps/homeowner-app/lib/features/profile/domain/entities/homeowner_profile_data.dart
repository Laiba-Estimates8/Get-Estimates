class HomeownerProfileData {
  const HomeownerProfileData({
    required this.name,
    required this.phoneNumber,
    this.city = '',
    this.photoUrl = '',
  });

  final String name;
  final String phoneNumber;
  final String city;
  final String photoUrl;
}
