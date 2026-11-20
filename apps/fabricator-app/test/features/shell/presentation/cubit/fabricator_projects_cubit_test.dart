import 'package:bloc_test/bloc_test.dart';
import 'package:app/features/shell/domain/entities/fabricator_business_overview.dart';
import 'package:app/features/estimates/shared/application/usecases/clear_saved_projects_glow_usecase.dart';
import 'package:app/features/shell/application/usecases/watch_fabricator_shell_projects_usecase.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_project.dart';
import 'package:app/features/shell/domain/repositories/fabricator_shell_projects_repository.dart';
import 'package:app/features/shell/presentation/cubit/fabricator_projects_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFabricatorShellProjectsRepository extends Mock
    implements FabricatorShellProjectsRepository {}

class _MockClearSavedProjectsGlowUseCase extends Mock
    implements ClearSavedProjectsGlowUseCase {}

void main() {
  late _MockFabricatorShellProjectsRepository repository;
  late _MockClearSavedProjectsGlowUseCase clearGlowUseCase;

  setUp(() {
    repository = _MockFabricatorShellProjectsRepository();
    clearGlowUseCase = _MockClearSavedProjectsGlowUseCase();
    when(() => clearGlowUseCase()).thenAnswer((_) async {});
  });

  test(
    'loads project snapshot and filters active projects through the cubit',
    () async {
      when(() => repository.watchProjects()).thenAnswer(
        (_) => Stream.value(
          const FabricatorShellProjectsSnapshot(
            currentUserId: 'fab-2',
            projects: [
              FabricatorShellProject(
                projectId: 'p-1',
                title: 'Main Gate',
                status: 'accepted',
                location: 'Lahore',
                windowsText: '2 panels',
                budgetText: 'PKR 120,000',
                estimatesText: '1 estimate',
                dateText: 'Today',
                customerBudgetPkr: 120000,
                source: FabricatorShellProjectSource.submittedBid,
              ),
              FabricatorShellProject(
                projectId: 'p-2',
                title: 'Sliding Window',
                status: 'pending',
                location: 'Karachi',
                windowsText: '4 windows',
                budgetText: 'PKR 90,000',
                estimatesText: '1 estimate',
                dateText: 'Today',
                customerBudgetPkr: 90000,
                source: FabricatorShellProjectSource.savedProject,
              ),
            ],
          ),
        ),
      );

      final cubit = FabricatorProjectsCubit(
        WatchFabricatorShellProjectsUseCase(repository),
        clearGlowUseCase,
      );
      await cubit.start();
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.loading, isFalse);
      expect(cubit.state.currentUserId, 'fab-2');
      expect(cubit.state.activeProjects, hasLength(1));
      expect(cubit.state.projects, hasLength(1));

      cubit.setFilter(FabricatorProjectFilter.accepted);

      expect(cubit.state.filter, FabricatorProjectFilter.accepted);
      expect(cubit.state.projects.single.projectId, 'p-1');

      await cubit.clearProjectGlow();
      verify(() => clearGlowUseCase()).called(1);
      await cubit.close();
    },
  );

  blocTest<FabricatorProjectsCubit, FabricatorProjectsState>(
    'period and metric changes recompute chart without changing project filter',
    build: () {
      when(() => repository.watchProjects()).thenAnswer(
        (_) => Stream.value(
          FabricatorShellProjectsSnapshot(
            currentUserId: 'fab-2',
            projects: [
              FabricatorShellProject(
                projectId: 'old-job',
                title: 'Gate',
                status: 'accepted',
                location: '',
                windowsText: '',
                budgetText: '',
                estimatesText: '',
                dateText: '',
                customerBudgetPkr: 0,
                source: FabricatorShellProjectSource.submittedBid,
                submittedAt: DateTime(2026, 11, 2),
              ),
              FabricatorShellProject(
                projectId: 'recent-bid',
                title: 'Windows',
                status: 'pending',
                location: '',
                windowsText: '',
                budgetText: '',
                estimatesText: '',
                dateText: '',
                customerBudgetPkr: 0,
                source: FabricatorShellProjectSource.submittedBid,
                submittedAt: DateTime(2026, 11, 19),
              ),
            ],
          ),
        ),
      );
      return FabricatorProjectsCubit(
        WatchFabricatorShellProjectsUseCase(repository),
        clearGlowUseCase,
        now: () => DateTime(2026, 11, 20, 16),
      );
    },
    act: (cubit) async {
      final ready = cubit.stream.firstWhere((state) => !state.loading);
      await cubit.start();
      await ready;
      cubit.selectOverview(metric: FabricatorOverviewMetric.jobs);
      cubit.selectOverview(period: FabricatorOverviewPeriod.month);
    },
    expect: () => [
      isA<FabricatorProjectsState>().having((s) => s.loading, 'loading', true),
      isA<FabricatorProjectsState>().having(
        (s) => s.overview.chartTotal,
        'week bids',
        1,
      ),
      isA<FabricatorProjectsState>().having(
        (s) => s.overview.chartTotal,
        'week jobs',
        0,
      ),
      isA<FabricatorProjectsState>()
          .having((s) => s.overview.chartTotal, 'month jobs', 1)
          .having(
            (s) => s.filter,
            'project filter',
            FabricatorProjectFilter.pending,
          ),
    ],
    verify: (_) => verify(() => repository.watchProjects()).called(1),
  );
}
