class FabricatorProfileData {
  const FabricatorProfileData({
    this.isVerified = false,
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
    required this.homeownerMessageInitiationEnabled,
    required this.fabricatorReplyEnabled,
    required this.subscriptionPublicStatus,
    required this.subscriptionPlanLabel,
    required this.subscriptionContactAdminRequired,
    this.subscriptionTrialEndsAt,
    this.subscriptionCurrentPeriodEndAt,
    this.subscriptionGraceEndsAt,
  });

  final String name;
  final bool isVerified;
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
  final bool homeownerMessageInitiationEnabled;
  final bool fabricatorReplyEnabled;
  final String subscriptionPublicStatus;
  final String subscriptionPlanLabel;
  final bool subscriptionContactAdminRequired;
  final DateTime? subscriptionTrialEndsAt;
  final DateTime? subscriptionCurrentPeriodEndAt;
  final DateTime? subscriptionGraceEndsAt;
}
