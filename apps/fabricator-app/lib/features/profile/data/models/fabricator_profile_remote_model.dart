class FabricatorProfileRemoteModel {
  const FabricatorProfileRemoteModel({
    required this.userId,
    required this.fullName,
    required this.phoneNumber,
    required this.email,
    required this.about,
    this.designerSpecialty = '',
    required this.workCategoryCode,
    required this.workCategoryLabel,
    required this.hasPasswordProvider,
    required this.isVerified,
    required this.city,
    required this.profileImageUrl,
    required this.publicProfileSlug,
    required this.publicShareUrl,
    required this.publicReviewsEnabled,
    required this.publicReviewsDailyCap,
    required this.publicReviewsDailyReceived,
    required this.publicReviewAverageRating,
    required this.publicReviewCount,
    required this.homeownerReviewAverageRating,
    required this.homeownerReviewCount,
  });

  final String userId;
  final String fullName;
  final String phoneNumber;
  final String email;
  final String about;
  final String designerSpecialty;
  final String workCategoryCode;
  final String workCategoryLabel;
  final bool hasPasswordProvider;
  final bool isVerified;
  final String city;
  final String profileImageUrl;
  final String publicProfileSlug;
  final String publicShareUrl;
  final bool publicReviewsEnabled;
  final int publicReviewsDailyCap;
  final int publicReviewsDailyReceived;
  final double publicReviewAverageRating;
  final int publicReviewCount;
  final double homeownerReviewAverageRating;
  final int homeownerReviewCount;
}
