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
      workCategoryCode: workCategoryCode,
      workCategoryLabel: workCategoryLabel,
      hasPasswordProvider: hasPasswordProvider,
      city: city,
      profileImageUrl: profileImageUrl,
    );
  }

  FabricatorProfileLocalModel toLocalModel() {
    return FabricatorProfileLocalModel(
      userId: userId,
      fullName: fullName,
      phoneNumber: phoneNumber,
      email: email,
      about: about,
      workCategoryCode: workCategoryCode,
      workCategoryLabel: workCategoryLabel,
      hasPasswordProvider: hasPasswordProvider,
      city: city,
      profileImageUrl: profileImageUrl,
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
      workCategoryCode: workCategoryCode,
      workCategoryLabel: workCategoryLabel,
      hasPasswordProvider: hasPasswordProvider,
      city: city,
      profileImageUrl: profileImageUrl,
    );
  }
}
