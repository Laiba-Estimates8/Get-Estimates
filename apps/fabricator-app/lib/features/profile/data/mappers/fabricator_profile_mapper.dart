import 'package:app/features/profile/data/models/fabricator_profile_local_model.dart';
import 'package:app/features/profile/data/models/fabricator_profile_remote_model.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';

extension FabricatorProfileRemoteModelMapper on FabricatorProfileRemoteModel {
  FabricatorProfile toEntity() {
    return FabricatorProfile(
      userId: userId,
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email,
      about: about,
      designerSpecialty: designerSpecialty,
      workCategoryCode: workCategoryCode,
      workCategoryLabel: workCategoryLabel,
      hasPasswordProvider: hasPasswordProvider,
      isVerified: isVerified,
      city: city,
      profileImageUrl: profileImageUrl,
      publicProfileSlug: publicProfileSlug,
      publicShareUrl: publicShareUrl,
      publicReviewsEnabled: publicReviewsEnabled,
      publicReviewsDailyCap: publicReviewsDailyCap,
      publicReviewsDailyReceived: publicReviewsDailyReceived,
      publicReviewAverageRating: publicReviewAverageRating,
      publicReviewCount: publicReviewCount,
      homeownerReviewAverageRating: homeownerReviewAverageRating,
      homeownerReviewCount: homeownerReviewCount,
    );
  }

  FabricatorProfileLocalModel toLocalModel() {
    return FabricatorProfileLocalModel(
      userId: userId,
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email,
      about: about,
      designerSpecialty: designerSpecialty,
      workCategoryCode: workCategoryCode,
      workCategoryLabel: workCategoryLabel,
      hasPasswordProvider: hasPasswordProvider,
      isVerified: isVerified,
      city: city,
      profileImageUrl: profileImageUrl,
      publicProfileSlug: publicProfileSlug,
      publicShareUrl: publicShareUrl,
      publicReviewsEnabled: publicReviewsEnabled,
      publicReviewsDailyCap: publicReviewsDailyCap,
      publicReviewsDailyReceived: publicReviewsDailyReceived,
      publicReviewAverageRating: publicReviewAverageRating,
      publicReviewCount: publicReviewCount,
      homeownerReviewAverageRating: homeownerReviewAverageRating,
      homeownerReviewCount: homeownerReviewCount,
    );
  }
}

extension FabricatorProfileLocalModelMapper on FabricatorProfileLocalModel {
  FabricatorProfile toEntity() {
    return FabricatorProfile(
      userId: userId,
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email,
      about: about,
      designerSpecialty: designerSpecialty,
      workCategoryCode: workCategoryCode,
      workCategoryLabel: workCategoryLabel,
      hasPasswordProvider: hasPasswordProvider,
      isVerified: isVerified,
      city: city,
      profileImageUrl: profileImageUrl,
      publicProfileSlug: publicProfileSlug,
      publicShareUrl: publicShareUrl,
      publicReviewsEnabled: publicReviewsEnabled,
      publicReviewsDailyCap: publicReviewsDailyCap,
      publicReviewsDailyReceived: publicReviewsDailyReceived,
      publicReviewAverageRating: publicReviewAverageRating,
      publicReviewCount: publicReviewCount,
      homeownerReviewAverageRating: homeownerReviewAverageRating,
      homeownerReviewCount: homeownerReviewCount,
    );
  }
}
