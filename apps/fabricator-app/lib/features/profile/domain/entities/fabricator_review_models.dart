enum FabricatorReviewType { public, homeowner }

class FabricatorReviewItem {
  const FabricatorReviewItem({
    required this.id,
    required this.type,
    required this.reviewerName,
    required this.reviewText,
    required this.rating,
    required this.status,
    this.city = '',
    this.projectTitle = '',
    this.submittedAt,
    this.verified = false,
  });

  final String id;
  final FabricatorReviewType type;
  final String reviewerName;
  final String reviewText;
  final double rating;
  final String status;
  final String city;
  final String projectTitle;
  final DateTime? submittedAt;
  final bool verified;

  String get displayReviewerName =>
      reviewerName.trim().isEmpty ? 'Anonymous' : reviewerName.trim();

  String get displayReviewText => reviewText.trim().isEmpty
      ? 'No written feedback provided.'
      : reviewText.trim();
}

class FabricatorReviewStats {
  const FabricatorReviewStats({this.averageRating = 0, this.reviewCount = 0});

  final double averageRating;
  final int reviewCount;

  bool get hasReviews => reviewCount > 0;

  String get averageLabel =>
      hasReviews ? averageRating.toStringAsFixed(1) : 'New';

  String get countLabel =>
      reviewCount == 1 ? '1 review' : '$reviewCount reviews';
}

class FabricatorReviewBundle {
  const FabricatorReviewBundle({
    required this.fabricatorId,
    required this.publicProfileSlug,
    required this.publicShareUrl,
    required this.publicReviewsEnabled,
    required this.publicReviewsDailyCap,
    required this.publicReviewsDailyReceived,
    required this.publicReviews,
    required this.homeownerReviews,
    required this.publicStats,
    required this.homeownerStats,
  });

  final String fabricatorId;
  final String publicProfileSlug;
  final String publicShareUrl;
  final bool publicReviewsEnabled;
  final int publicReviewsDailyCap;
  final int publicReviewsDailyReceived;
  final List<FabricatorReviewItem> publicReviews;
  final List<FabricatorReviewItem> homeownerReviews;
  final FabricatorReviewStats publicStats;
  final FabricatorReviewStats homeownerStats;

  bool get publicReviewCapReached =>
      publicReviewsDailyCap > 0 &&
      publicReviewsDailyReceived >= publicReviewsDailyCap;

  String get publicReviewAvailabilityMessage {
    if (!publicReviewsEnabled) {
      return 'Public reviews are currently disabled for this profile.';
    }
    if (publicReviewCapReached) {
      return 'Public reviews are full for today. Please try again tomorrow.';
    }
    if (publicReviewsDailyCap > 0) {
      return '$publicReviewsDailyReceived / $publicReviewsDailyCap public reviews received today.';
    }
    return 'Public reviews are open on this profile.';
  }
}

class SubmitFabricatorPublicReviewInput {
  const SubmitFabricatorPublicReviewInput({
    required this.fabricatorId,
    required this.fabricatorSlug,
    required this.displayName,
    required this.reviewText,
    required this.rating,
    this.city = '',
  });

  final String fabricatorId;
  final String fabricatorSlug;
  final String displayName;
  final String reviewText;
  final double rating;
  final String city;
}
