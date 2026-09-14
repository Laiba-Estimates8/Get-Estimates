import 'package:app/features/estimates/shared/application/usecases/publish_saved_project_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_estimate_with_side_effects_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_saved_project_usecase.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimates_state.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_projects_state.dart';
import 'package:app/features/estimates/shared/domain/repositories/estimate_publish_repository.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_estimates_repository.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_projects_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'account switch after local save cannot publish under another owner',
    () async {
      var owner = 'first';
      final saved = _FakeSavedEstimatesRepository()
        ..onSave = () => owner = 'second';
      final remote = _FakeEstimatePublishRepository();
      final useCase = SaveEstimateWithSideEffectsUseCase(
        SaveSavedEstimateUseCase(saved),
        remote,
        currentUserId: () => owner,
      );
      await expectLater(
        useCase(
          const EstimateDraft(designId: 'draft', title: 'Draft'),
          total: 100,
        ),
        throwsStateError,
      );
      expect(remote.savedDrafts, isEmpty);
    },
  );
  test(
    'save estimate with side effects persists locally before publishing',
    () async {
      final savedEstimatesRepository = _FakeSavedEstimatesRepository();
      final publishRepository = _FakeEstimatePublishRepository();
      final useCase = SaveEstimateWithSideEffectsUseCase(
        SaveSavedEstimateUseCase(savedEstimatesRepository),
        publishRepository,
      );

      const draft = EstimateDraft(
        designId: 'main-gate-estimate',
        title: 'Main Gate',
        flowLabel: 'Main Gate',
      );

      await useCase(draft, total: 24000);

      expect(
        savedEstimatesRepository.savedDrafts.single.draft.designId,
        draft.designId,
      );
      expect(savedEstimatesRepository.savedDrafts.single.draft.totalPkr, 24000);
      expect(savedEstimatesRepository.savedDrafts.single.triggerGlow, isTrue);
      expect(publishRepository.savedDrafts.single.draft, same(draft));
      expect(publishRepository.savedDrafts.single.total, 24000);
    },
  );

  test('publish saved project persists locally after remote publish', () async {
    final savedProjectsRepository = _FakeSavedProjectsRepository();
    final publishRepository = _FakeEstimatePublishRepository();
    final useCase = PublishSavedProjectUseCase(
      SaveSavedProjectUseCase(savedProjectsRepository),
      publishRepository,
    );

    const project = SavedProject(
      designId: 'aluminum-panels-estimate',
      title: 'Aluminum Panels',
      status: 'Open',
      windowsText: '2 windows',
    );

    await useCase(project, triggerGlow: false);

    expect(savedProjectsRepository.savedProjects.single.project, same(project));
    expect(savedProjectsRepository.savedProjects.single.triggerGlow, isFalse);
    expect(publishRepository.publishedProjects.single, same(project));
  });

  test('failed publish never creates a locally posted project', () async {
    final savedProjectsRepository = _FakeSavedProjectsRepository();
    final publishRepository = _FakeEstimatePublishRepository()
      ..failPublish = true;
    final useCase = PublishSavedProjectUseCase(
      SaveSavedProjectUseCase(savedProjectsRepository),
      publishRepository,
    );
    const project = SavedProject(
      designId: 'draft',
      title: 'Draft',
      status: 'Open',
      windowsText: '1 window',
    );
    await expectLater(useCase(project), throwsStateError);
    expect(savedProjectsRepository.savedProjects, isEmpty);
  });
}

class _FakeSavedEstimatesRepository implements SavedEstimatesRepository {
  void Function()? onSave;
  final List<({EstimateDraft draft, bool triggerGlow})> savedDrafts = [];

  @override
  Future<void> clearGlow() async {}

  @override
  Future<bool> deleteEstimateByDesignId(String designId) async => false;

  @override
  Future<SavedEstimatesStateEntity> loadState() async =>
      const SavedEstimatesStateEntity();

  @override
  Future<void> saveEstimate(
    EstimateDraft draft, {
    bool triggerGlow = true,
  }) async {
    savedDrafts.add((draft: draft, triggerGlow: triggerGlow));
    onSave?.call();
  }

  @override
  Stream<SavedEstimatesStateEntity> watchState() async* {
    yield const SavedEstimatesStateEntity(estimates: <SavedEstimate>[]);
  }
}

class _FakeSavedProjectsRepository implements SavedProjectsRepository {
  final List<({SavedProject project, bool triggerGlow})> savedProjects = [];

  @override
  Future<void> clearGlow() async {}

  @override
  Future<SavedProjectsStateEntity> loadState() async =>
      const SavedProjectsStateEntity();

  @override
  Future<void> saveProject(
    SavedProject project, {
    bool triggerGlow = true,
  }) async {
    savedProjects.add((project: project, triggerGlow: triggerGlow));
  }

  @override
  Stream<SavedProjectsStateEntity> watchState() async* {
    yield const SavedProjectsStateEntity(projects: <SavedProject>[]);
  }
}

class _FakeEstimatePublishRepository implements EstimatePublishRepository {
  bool failPublish = false;
  final List<({EstimateDraft draft, double total})> savedDrafts = [];
  final List<SavedProject> publishedProjects = [];

  @override
  Future<void> publishSavedProject(SavedProject project) async {
    if (failPublish) throw StateError('Posting not available');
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
