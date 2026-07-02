import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';

abstract class EstimatePublishRepository {
  Future<void> saveEstimate(EstimateDraft draft, {required double total});

  Future<void> publishSavedProject(SavedProject project);
}
