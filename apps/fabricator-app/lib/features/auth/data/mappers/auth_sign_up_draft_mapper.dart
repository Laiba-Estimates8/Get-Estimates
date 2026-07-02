import 'package:app/features/auth/data/models/auth_sign_up_draft_model.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';

extension AuthSignUpDraftModelMapper on AuthSignUpDraftModel {
  AuthSignUpDraft toEntity() {
    return AuthSignUpDraft(
      role: role == 'architect'
          ? AuthUserRole.architect
          : AuthUserRole.fabricator,
      fullName: fullName,
      city: city,
      phoneNumber: phoneNumber,
      password: password,
    );
  }
}

extension AuthSignUpDraftEntityMapper on AuthSignUpDraft {
  AuthSignUpDraftModel toModel() {
    return AuthSignUpDraftModel(
      role: role.name,
      fullName: fullName,
      city: city,
      phoneNumber: phoneNumber,
      password: password,
    );
  }
}
