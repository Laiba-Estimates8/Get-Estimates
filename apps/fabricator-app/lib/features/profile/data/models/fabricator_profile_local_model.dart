import 'dart:convert';

class FabricatorProfileLocalModel {
  const FabricatorProfileLocalModel({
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

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'userId': userId,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'email': email,
      'about': about,
      'designerSpecialty': designerSpecialty,
      'workCategoryCode': workCategoryCode,
      'workCategoryLabel': workCategoryLabel,
      'hasPasswordProvider': hasPasswordProvider,
      'isVerified': isVerified,
      'city': city,
      'profileImageUrl': profileImageUrl,
      'publicProfileSlug': publicProfileSlug,
      'publicShareUrl': publicShareUrl,
      'publicReviewsEnabled': publicReviewsEnabled,
      'publicReviewsDailyCap': publicReviewsDailyCap,
      'publicReviewsDailyReceived': publicReviewsDailyReceived,
      'publicReviewAverageRating': publicReviewAverageRating,
      'publicReviewCount': publicReviewCount,
      'homeownerReviewAverageRating': homeownerReviewAverageRating,
      'homeownerReviewCount': homeownerReviewCount,
    };
  }

  String encode() => jsonEncode(toJson());

  static FabricatorProfileLocalModel? decode(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      return null;
    }
    return FabricatorProfileLocalModel(
      userId: decoded['userId']?.toString() ?? '',
      fullName: decoded['fullName']?.toString() ?? '',
      phoneNumber: decoded['phoneNumber']?.toString() ?? '',
      email: decoded['email']?.toString() ?? '',
      about: decoded['about']?.toString() ?? '',
      designerSpecialty: decoded['designerSpecialty']?.toString() ?? '',
      workCategoryCode: decoded['workCategoryCode']?.toString() ?? '',
      workCategoryLabel: decoded['workCategoryLabel']?.toString() ?? '',
      hasPasswordProvider: decoded['hasPasswordProvider'] == true,
      isVerified: decoded['isVerified'] == true,
      city: decoded['city']?.toString() ?? '',
      profileImageUrl: decoded['profileImageUrl']?.toString() ?? '',
      publicProfileSlug: decoded['publicProfileSlug']?.toString() ?? '',
      publicShareUrl: decoded['publicShareUrl']?.toString() ?? '',
      publicReviewsEnabled: decoded['publicReviewsEnabled'] == true,
      publicReviewsDailyCap: _intValue(decoded['publicReviewsDailyCap']),
      publicReviewsDailyReceived: _intValue(
        decoded['publicReviewsDailyReceived'],
      ),
      publicReviewAverageRating: _doubleValue(
        decoded['publicReviewAverageRating'],
      ),
      publicReviewCount: _intValue(decoded['publicReviewCount']),
      homeownerReviewAverageRating: _doubleValue(
        decoded['homeownerReviewAverageRating'],
      ),
      homeownerReviewCount: _intValue(decoded['homeownerReviewCount']),
    );
  }

  static int _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _doubleValue(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}
