import 'package:app/core/persistence/homeowner_offline_bootstrap.dart';
import 'package:app/features/estimates/shared/application/usecases/clear_saved_estimates_glow_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/delete_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_saved_project_usecase.dart';
import 'package:app/features/estimates/shared/data/datasources/saved_estimates_local_datasource.dart';
import 'package:app/features/estimates/shared/data/repositories/saved_estimates_repository_impl.dart';
import 'package:app/features/estimates/shared/data/repositories/saved_projects_repository_impl.dart';
import 'package:app/features/estimates/shared/data/services/saved_estimate_cloud_service.dart';
import 'package:app/features/estimates/shared/data/stores/saved_estimates_store.dart';
import 'package:app/features/estimates/shared/data/stores/saved_projects_store.dart';
import 'package:app/features/estimates/shared/data/sync/saved_estimate_sync_handler.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_estimates_repository.dart';

class HomeownerEstimateFeatureAccess {
  HomeownerEstimateFeatureAccess._();

  static final SavedEstimatesRepositoryImpl _savedEstimatesRepository =
      SavedEstimatesRepositoryImpl(
        localDatasource: SavedEstimatesLocalDatasource(
          HomeownerOfflineBootstrap.instance.database,
        ),
        ownerScopeResolver:
            HomeownerOfflineBootstrap.instance.ownerScopeResolver,
        cloudService: const SavedEstimateCloudService(),
        store: SavedEstimatesStore.instance,
        database: HomeownerOfflineBootstrap.instance.database,
        syncScheduler: HomeownerOfflineBootstrap.instance.syncScheduler,
      );
  static final SavedProjectsRepositoryImpl _savedProjectsRepository =
      SavedProjectsRepositoryImpl(SavedProjectsStore.instance);
  static final SavedEstimateSyncHandler _savedEstimateSyncHandler =
      SavedEstimateSyncHandler(
        localDatasource: SavedEstimatesLocalDatasource(
          HomeownerOfflineBootstrap.instance.database,
        ),
        ownerScopeResolver:
            HomeownerOfflineBootstrap.instance.ownerScopeResolver,
        cloudService: const SavedEstimateCloudService(),
      );
  static final bool _syncHandlerRegistered = _registerSyncHandler();

  static SavedEstimatesRepository get savedEstimatesRepository =>
      _savedEstimatesRepository;

  static bool _registerSyncHandler() {
    HomeownerOfflineBootstrap.instance.syncHandlerRegistry.register(
      _savedEstimateSyncHandler,
    );
    return true;
  }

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

  static Stream<List<SavedEstimate>> watchCurrentScopeEstimates() =>
      _registeredRepository.watchCurrentScopeEstimates();

  static Stream<List<SavedEstimate>> watchSavedEstimatesForUser(
    String userId,
  ) => _registeredRepository.watchSavedEstimatesForUser(userId);

  static Future<void> refreshCurrentScopeEstimates() =>
      _registeredRepository.refreshCurrentScopeEstimates();

  static Future<void> refreshSavedEstimatesForUser(String userId) =>
      _registeredRepository.refreshSavedEstimatesForUser(userId);

  static Stream<List<EstimateDraft>> watchCurrentScopeDrafts({
    String? flowType,
  }) => _registeredRepository.watchCurrentScopeDrafts(flowType: flowType);

  static Future<void> saveDraft({
    required String draftId,
    required String flowType,
    required String draftKey,
    required Map<String, dynamic> payload,
    String? linkedEstimateLocalId,
  }) {
    return _registeredRepository.saveDraft(
      draftId: draftId,
      flowType: flowType,
      draftKey: draftKey,
      payload: payload,
      linkedEstimateLocalId: linkedEstimateLocalId,
    );
  }

  static Future<void> deleteDraft(String draftId) =>
      _registeredRepository.deleteDraft(draftId);

  static Future<void> markEstimatesAsBuildBoardOnly(
    Iterable<String> designIds,
  ) async {
    final linkedIds = designIds.where((id) => id.trim().isNotEmpty).toSet();
    if (linkedIds.isEmpty) return;
    final estimates = await watchCurrentScopeEstimates().first;
    for (final estimate in estimates) {
      if (!linkedIds.contains(estimate.designId) || estimate.isBuildBoardOnly) {
        continue;
      }
      await saveEstimate(
        designId: estimate.designId,
        title: estimate.title,
        folderIconId: estimate.folderIconId,
        flowLabel: estimate.flowLabel,
        detailPayload: <String, dynamic>{
          ...estimate.detailPayload,
          'boardEstimateMode': true,
        },
        triggerGlow: false,
      );
    }
  }

  static SavedEstimatesRepositoryImpl get _registeredRepository {
    if (_syncHandlerRegistered) {
      return _savedEstimatesRepository;
    }
    return _savedEstimatesRepository;
  }
}
