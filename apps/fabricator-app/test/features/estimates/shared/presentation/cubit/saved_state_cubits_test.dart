import 'package:app/features/estimates/shared/application/usecases/clear_saved_estimates_glow_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/clear_saved_projects_glow_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/delete_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/publish_saved_project_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_estimate_with_side_effects_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_saved_project_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/watch_saved_estimates_state_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/watch_saved_projects_state_usecase.dart';
import 'package:app/features/estimates/shared/data/datasources/estimate_draft_local_datasource.dart';
import 'package:app/features/estimates/shared/data/datasources/saved_estimates_local_datasource.dart';
import 'package:app/features/estimates/shared/data/datasources/saved_projects_local_datasource.dart';
import 'package:app/features/estimates/shared/data/repositories/estimate_draft_repository_impl.dart';
import 'package:app/features/estimates/shared/data/repositories/saved_estimates_repository_impl.dart';
import 'package:app/features/estimates/shared/data/repositories/saved_projects_repository_impl.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:app/features/estimates/shared/domain/repositories/estimate_publish_repository.dart';
import 'package:app/features/estimates/shared/presentation/cubit/estimate_action_cubit.dart';
import 'package:app/features/estimates/shared/presentation/cubit/saved_estimates_cubit.dart';
import 'package:app/features/estimates/shared/presentation/cubit/saved_projects_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
    'saved estimates cubit persists, exposes, and deletes saved items',
    () async {
      final draftLocalDataSource = EstimateDraftLocalDataSource();
      final localDataSource = SavedEstimatesLocalDataSource();
      final repository = SavedEstimatesRepositoryImpl(
        localDataSource,
        draftLocalDataSource,
      );
      final draftRepository = EstimateDraftRepositoryImpl(draftLocalDataSource);
      final cubit = SavedEstimatesCubit(
        WatchSavedEstimatesStateUseCase(repository),
        SaveSavedEstimateUseCase(repository),
        DeleteSavedEstimateUseCase(repository),
        ClearSavedEstimatesGlowUseCase(repository),
      );

      addTearDown(cubit.close);
      addTearDown(localDataSource.dispose);

      await Future<void>.delayed(Duration.zero);

      await cubit.saveEstimate(
        const EstimateDraft(
          designId: 'window-1',
          title: 'Kitchen Window',
          flowLabel: 'Windows',
          previewImageAsset: 'assets/images/window_estimate_preview.png',
          windowEstimates: <Map<String, dynamic>>[
            <String, dynamic>{'window_name': 'Kitchen Window'},
          ],
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.estimates, hasLength(1));
      expect(cubit.state.estimates.first.title, 'Kitchen Window');
      expect(cubit.state.showGlow, isTrue);

      final draft = await draftRepository.loadDraft('window-1');
      expect(draft, isNotNull);
      expect(draft?.windowEstimates, hasLength(1));

      final deleted = await cubit.deleteEstimateByDesignId('window-1');
      await Future<void>.delayed(Duration.zero);

      expect(deleted, isTrue);
      expect(cubit.state.estimates, isEmpty);
    },
  );

  test('saved projects cubit persists projects and clears glow', () async {
    final localDataSource = SavedProjectsLocalDataSource();
    final repository = SavedProjectsRepositoryImpl(localDataSource);
    final cubit = SavedProjectsCubit(
      WatchSavedProjectsStateUseCase(repository),
      SaveSavedProjectUseCase(repository),
      ClearSavedProjectsGlowUseCase(repository),
    );

    addTearDown(cubit.close);
    addTearDown(localDataSource.dispose);

    await Future<void>.delayed(Duration.zero);

    await cubit.saveProject(
      const SavedProject(
        designId: 'project-1',
        title: 'Front Elevation',
        status: 'Open',
        windowsText: '2 windows',
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.projects, hasLength(1));
    expect(cubit.state.projects.first.title, 'Front Elevation');
    expect(cubit.state.showGlow, isTrue);

    await cubit.clearGlow();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.showGlow, isFalse);
  });

  test(
    'estimate action cubit saves, publishes, and deletes through shared flow',
    () async {
      final draftLocalDataSource = EstimateDraftLocalDataSource();
      final estimatesLocalDataSource = SavedEstimatesLocalDataSource();
      final projectsLocalDataSource = SavedProjectsLocalDataSource();
      final estimatesRepository = SavedEstimatesRepositoryImpl(
        estimatesLocalDataSource,
        draftLocalDataSource,
      );
      final projectsRepository = SavedProjectsRepositoryImpl(
        projectsLocalDataSource,
      );
      final publishRepository = _FakeEstimatePublishRepository();
      final cubit = EstimateActionCubit(
        SaveEstimateWithSideEffectsUseCase(
          SaveSavedEstimateUseCase(estimatesRepository),
          publishRepository,
        ),
        PublishSavedProjectUseCase(
          SaveSavedProjectUseCase(projectsRepository),
          publishRepository,
        ),
        DeleteSavedEstimateUseCase(estimatesRepository),
      );

      addTearDown(cubit.close);
      addTearDown(estimatesLocalDataSource.dispose);
      addTearDown(projectsLocalDataSource.dispose);

      const draft = EstimateDraft(
        designId: 'window-2',
        title: 'Bedroom Window',
        flowLabel: 'Windows',
      );

      final saved = await cubit.saveEstimate(
        draft,
        total: 18000,
        successMessage: 'Estimate saved successfully.',
      );

      expect(saved, isTrue);
      expect(cubit.state.status, EstimateActionStatus.success);
      expect(cubit.state.successMessage, 'Estimate saved successfully.');
      expect(publishRepository.savedDrafts, hasLength(1));

      final published = await cubit.publishProject(
        draft: draft,
        total: 18000,
        project: const SavedProject(
          designId: 'window-2',
          title: 'Bedroom Window',
          status: 'Open',
          windowsText: '2 windows',
        ),
        successMessage: 'Project published.',
      );

      expect(published, isTrue);
      expect(cubit.state.status, EstimateActionStatus.success);
      expect(cubit.state.successMessage, 'Project published.');
      expect(publishRepository.savedDrafts, hasLength(2));
      expect(publishRepository.publishedProjects, hasLength(1));

      final deleted = await cubit.deleteEstimateByDesignId(
        'window-2',
        successMessage: 'Estimate deleted.',
      );

      expect(deleted, isTrue);
      expect(cubit.state.status, EstimateActionStatus.success);
      expect(cubit.state.successMessage, 'Estimate deleted.');
    },
  );
}

class _FakeEstimatePublishRepository implements EstimatePublishRepository {
  final List<({EstimateDraft draft, double total})> savedDrafts = [];
  final List<SavedProject> publishedProjects = [];

  @override
  Future<void> publishSavedProject(SavedProject project) async {
    publishedProjects.add(project);
  }

  @override
  Future<void> saveEstimate(
    EstimateDraft draft, {
    required double total,
  }) async {
    savedDrafts.add((draft: draft, total: total));
  }
}
