import 'package:app/features/auth/domain/entities/fabricator_verification_draft.dart';

abstract class FabricatorVerificationDraftRepository {
  Future<FabricatorVerificationDraft?> loadDraft();

  Future<void> saveDraft(FabricatorVerificationDraft draft);

  Future<void> clearDraft();
}
