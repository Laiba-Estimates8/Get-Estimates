import 'package:app/features/estimates/shared/application/usecases/clear_saved_estimates_glow_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/delete_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_saved_project_usecase.dart';
import 'package:app/features/estimates/shared/data/repositories/saved_estimates_repository_impl.dart';
import 'package:app/features/estimates/shared/data/repositories/saved_projects_repository_impl.dart';
import 'package:app/features/estimates/shared/data/stores/saved_estimates_store.dart';
import 'package:app/features/estimates/shared/data/stores/saved_projects_store.dart';

class HomeownerEstimateFeatureAccess {
  HomeownerEstimateFeatureAccess._();

  static final SavedEstimatesRepositoryImpl _savedEstimatesRepository =
      SavedEstimatesRepositoryImpl(SavedEstimatesStore.instance);
  static final SavedProjectsRepositoryImpl _savedProjectsRepository =
      SavedProjectsRepositoryImpl(SavedProjectsStore.instance);

  static final SaveSavedEstimateUseCase saveEstimate = SaveSavedEstimateUseCase(
    _savedEstimatesRepository,
  );
  static final DeleteSavedEstimateUseCase deleteEstimate =
      DeleteSavedEstimateUseCase(_savedEstimatesRepository);
  static final ClearSavedEstimatesGlowUseCase clearSavedEstimateGlow =
      ClearSavedEstimatesGlowUseCase(_savedEstimatesRepository);
  static final SaveSavedProjectUseCase saveProject = SaveSavedProjectUseCase(
    _savedProjectsRepository,
  );
}
