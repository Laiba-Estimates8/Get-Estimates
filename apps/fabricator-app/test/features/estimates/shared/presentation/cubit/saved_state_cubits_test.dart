import 'package:app/features/estimates/shared/application/usecases/clear_saved_estimates_glow_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/clear_saved_projects_glow_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/delete_saved_estimate_usecase.dart';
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
}
