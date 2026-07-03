import 'package:app/features/auth/data/datasources/fabricator_verification_draft_local_datasource.dart';
import 'package:app/features/auth/data/models/fabricator_verification_draft_model.dart';
import 'package:app/features/auth/domain/entities/fabricator_verification_draft.dart';
import 'package:app/features/auth/domain/repositories/fabricator_verification_draft_repository.dart';

class FabricatorVerificationDraftRepositoryImpl
    implements FabricatorVerificationDraftRepository {
  FabricatorVerificationDraftRepositoryImpl(this._localDataSource);

  final FabricatorVerificationDraftLocalDataSource _localDataSource;

  @override
  Future<FabricatorVerificationDraft?> loadDraft() async {
    final model = await _localDataSource.loadDraft();
    return model?.toEntity();
  }

  @override
  Future<void> saveDraft(FabricatorVerificationDraft draft) {
    return _localDataSource.saveDraft(
      FabricatorVerificationDraftModel.fromEntity(draft),
    );
  }

  @override
  Future<void> clearDraft() {
    return _localDataSource.clearDraft();
  }
}
