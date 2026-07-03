import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';

abstract class EstimateDraftRepository {
  Future<EstimateDraft?> loadDraft(String designId);

  Future<void> saveDraft(EstimateDraft draft);

  Future<void> clearDraft(String designId);
}
