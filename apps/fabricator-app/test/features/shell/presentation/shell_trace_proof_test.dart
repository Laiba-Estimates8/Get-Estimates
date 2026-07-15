import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/logging/route_logging.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:app/features/estimates/shared/application/usecases/clear_saved_projects_glow_usecase.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_projects_state.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_projects_repository.dart';
import 'package:app/features/shell/application/usecases/watch_fabricator_shell_projects_usecase.dart';
import 'package:app/features/shell/data/repositories/fabricator_shell_projects_repository_impl.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_snapshot.dart';
import 'package:app/features/shell/domain/repositories/fabricator_shell_repository.dart';
import 'package:app/features/shell/presentation/cubit/fabricator_projects_cubit.dart';
import 'package:app/shared/presentation/bloc_observer/app_bloc_observer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockBidProjectsRepository extends Mock
    implements FabricatorBidProjectsRepositoryContract {}

class _MockSavedProjectsRepository extends Mock
    implements SavedProjectsRepository {}

class _MockShellRepository extends Mock implements FabricatorShellRepository {}

class _MockClearSavedProjectsGlowUseCase extends Mock
    implements ClearSavedProjectsGlowUseCase {}

void main() {
  late _MockBidProjectsRepository bidProjectsRepository;
  late _MockSavedProjectsRepository savedProjectsRepository;
  late _MockShellRepository shellRepository;
  late _MockClearSavedProjectsGlowUseCase clearGlowUseCase;
  late BlocObserver previousObserver;
  late List<String> logLines;

  setUp(() {
    bidProjectsRepository = _MockBidProjectsRepository();
    savedProjectsRepository = _MockSavedProjectsRepository();
    shellRepository = _MockShellRepository();
    clearGlowUseCase = _MockClearSavedProjectsGlowUseCase();
    previousObserver = Bloc.observer;
    logLines = <String>[];
    FabricatorLogger.testListener = logLines.add;
    Bloc.observer = AppBlocObserver();
    FabricatorLogger.clearTrace();

    when(() => clearGlowUseCase()).thenAnswer((_) async {});
    when(() => bidProjectsRepository.watchMySubmittedBids()).thenAnswer(
      (_) => Stream.value(const <FabricatorSubmittedBidProject>[
        FabricatorSubmittedBidProject(
          bidProjectId: 'bid-101',
          title: 'Main Gate',
          status: 'accepted',
          location: 'Lahore',
          customerName: 'Hassan',
          windowsText: '2 panels',
          sizeText: '8x10',
          tags: <String>['Gate'],
          budgetText: 'PKR 120,000',
          estimatesText: '1 estimate',
          dateText: 'Today',
          postedAgoText: 'Just now',
          customerBudgetPkr: 120000,
          submittedAt: null,
        ),
      ]),
    );
    when(
      () => savedProjectsRepository.watchState(),
    ).thenAnswer((_) => Stream.value(const SavedProjectsStateEntity()));
    when(() => shellRepository.watchShellSnapshot()).thenAnswer(
      (_) => Stream.value(
        const Success(
          FabricatorShellSnapshot(
            availability: FabricatorShellAvailability.available,
            currentUserId: 'fab-trace-user',
            displayName: 'Trace Fabricator',
            profileImageUrl: '',
          ),
        ),
      ),
    );
  });

  tearDown(() {
    FabricatorLogger.testListener = null;
    Bloc.observer = previousObserver;
    FabricatorLogger.clearTrace();
  });

  testWidgets(
    'captures one shared trace across route ui state and repository',
    (WidgetTester tester) async {
      const traceId = 'trace-shell-proof';
      final shellProjectsRepository = FabricatorShellProjectsRepositoryImpl(
        bidProjectsRepository,
        savedProjectsRepository,
        shellRepository,
      );
      final coordinator = RouteLoggingCoordinator.forTest();

      final router = GoRouter(
        initialLocation: '/home',
        observers: <NavigatorObserver>[coordinator.buildObserver()],
        routes: <RouteBase>[
          GoRoute(
            path: '/home',
            name: '/home',
            pageBuilder: (context, state) {
              final routeLogState = coordinator.ensureNavigationStart(state);
              return MaterialPage<void>(
                key: state.pageKey,
                name: '/home',
                arguments: routeLogState,
                child: Builder(
                  builder: (context) {
                    return Scaffold(
                      body: Center(
                        child: TextButton(
                          onPressed: () {
                            FabricatorLogger.activateTrace(traceId);
                            FabricatorLogger.uiAction(
                              'shell_bottom_nav_tap',
                              <String, Object?>{
                                'traceId': traceId,
                                'feature': 'shell',
                                'tab': 'projects',
                                'routeName': '/projects',
                                'outcome': 'authGranted',
                              },
                            );
                            context.goNamed(
                              '/projects',
                              extra: <String, dynamic>{'traceId': traceId},
                            );
                          },
                          child: const Text('Open Projects'),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
          GoRoute(
            path: '/projects',
            name: '/projects',
            pageBuilder: (context, state) {
              final routeLogState = coordinator.ensureNavigationStart(state);
              return MaterialPage<void>(
                key: state.pageKey,
                name: '/projects',
                arguments: routeLogState,
                child: BlocProvider(
                  lazy: false,
                  create: (_) => FabricatorProjectsCubit(
                    WatchFabricatorShellProjectsUseCase(
                      shellProjectsRepository,
                    ),
                    clearGlowUseCase,
                  )..start(),
                  child: const Scaffold(body: SizedBox.shrink()),
                ),
              );
            },
          ),
        ],
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Projects'));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(
        logLines.any(
          (line) =>
              line.contains('"event":"ui_action"') &&
              line.contains('"traceId":"$traceId"') &&
              line.contains('"action":"shell_bottom_nav_tap"'),
        ),
        isTrue,
      );
      expect(
        logLines.any(
          (line) =>
              line.contains('"event":"route_navigate_complete"') &&
              line.contains('"traceId":"$traceId"') &&
              line.contains('"path":"/projects"'),
        ),
        isTrue,
      );
      expect(
        logLines.any(
          (line) =>
              line.contains('"event":"cubit_watch_result"') &&
              line.contains('"traceId":"$traceId"') &&
              line.contains('"owner":"FabricatorProjectsCubit"'),
        ),
        isTrue,
      );
      expect(
        logLines.any(
          (line) =>
              line.contains('"event":"repository_watch_start"') &&
              line.contains('"traceId":"$traceId"') &&
              line.contains('"repository":"FabricatorShellProjectsRepository"'),
        ),
        isTrue,
      );
      expect(
        logLines.any(
          (line) =>
              line.contains('"event":"repository_watch_result"') &&
              line.contains('"traceId":"$traceId"') &&
              line.contains('"mergedProjectCount":1'),
        ),
        isTrue,
      );
    },
  );
}
