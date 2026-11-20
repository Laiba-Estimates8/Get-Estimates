import 'dart:async';

import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_projects_state.dart';
import 'package:app/features/estimates/shared/domain/repositories/saved_projects_repository.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_project.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_snapshot.dart';
import 'package:app/features/shell/domain/repositories/fabricator_shell_projects_repository.dart';
import 'package:app/features/shell/domain/repositories/fabricator_shell_repository.dart';

class FabricatorShellProjectsRepositoryImpl
    implements FabricatorShellProjectsRepository {
  FabricatorShellProjectsRepositoryImpl(
    this._bidProjectsRepository,
    this._savedProjectsRepository,
    this._shellRepository,
  );

  final FabricatorBidProjectsRepositoryContract _bidProjectsRepository;
  final SavedProjectsRepository _savedProjectsRepository;
  final FabricatorShellRepository _shellRepository;

  @override
  Stream<FabricatorShellProjectsSnapshot> watchProjects() {
    final traceId = FabricatorLogger.ensureTraceId('shell-projects');
    late final StreamController<FabricatorShellProjectsSnapshot> controller;
    StreamSubscription<List<FabricatorSubmittedBidProject>>? submittedBidsSub;
    StreamSubscription<SavedProjectsStateEntity>? savedProjectsSub;
    StreamSubscription<Result<FabricatorShellSnapshot>>? shellSub;

    var submittedBids = const <FabricatorSubmittedBidProject>[];
    var savedProjects = const <SavedProject>[];
    var currentUserId = '';

    void emitSnapshot() {
      if (controller.isClosed) {
        return;
      }
      final snapshot = FabricatorShellProjectsSnapshot(
        currentUserId: currentUserId,
        projects: _mergeProjects(
          submittedBids: submittedBids,
          savedProjects: savedProjects,
          currentUserId: currentUserId,
        ),
      );
      FabricatorLogger.info('repository_watch_result', <String, Object?>{
        'traceId': traceId,
        'feature': 'shell_projects',
        'repository': 'FabricatorShellProjectsRepository',
        'operation': 'watchProjects',
        'submittedBidCount': submittedBids.length,
        'savedProjectCount': savedProjects.length,
        'mergedProjectCount': snapshot.projects.length,
        'hasCurrentUserId': currentUserId.isNotEmpty,
      });
      controller.add(snapshot);
    }

    controller = StreamController<FabricatorShellProjectsSnapshot>.broadcast(
      onListen: () {
        FabricatorLogger.info('repository_watch_start', <String, Object?>{
          'traceId': traceId,
          'feature': 'shell_projects',
          'repository': 'FabricatorShellProjectsRepository',
          'operation': 'watchProjects',
          'sources': const <String>[
            'submittedBids',
            'savedProjects',
            'shellSnapshot',
          ],
        });
        submittedBidsSub = _bidProjectsRepository.watchMySubmittedBids().listen(
          (items) {
            submittedBids = items;
            emitSnapshot();
          },
          onError: (Object error, StackTrace stackTrace) {
            FabricatorLogger.error('repository_watch_error', <String, Object?>{
              'traceId': traceId,
              'feature': 'shell_projects',
              'repository': 'FabricatorShellProjectsRepository',
              'operation': 'watchMySubmittedBids',
              'source': 'submittedBids',
              'errorType': error.runtimeType.toString(),
              'error': error.toString(),
            });
            controller.addError(error, stackTrace);
          },
        );
        savedProjectsSub = _savedProjectsRepository.watchState().listen(
          (state) {
            savedProjects = state.projects;
            emitSnapshot();
          },
          onError: (Object error, StackTrace stackTrace) {
            FabricatorLogger.error('repository_watch_error', <String, Object?>{
              'traceId': traceId,
              'feature': 'shell_projects',
              'repository': 'FabricatorShellProjectsRepository',
              'operation': 'watchState',
              'source': 'savedProjects',
              'errorType': error.runtimeType.toString(),
              'error': error.toString(),
            });
            controller.addError(error, stackTrace);
          },
        );
        shellSub = _shellRepository.watchShellSnapshot().listen(
          (result) {
            result.when(
              success: (snapshot) {
                currentUserId =
                    snapshot.availability ==
                        FabricatorShellAvailability.available
                    ? snapshot.currentUserId
                    : '';
                emitSnapshot();
              },
              failure: (failure) {
                FabricatorLogger.warning(
                  'repository_watch_warning',
                  <String, Object?>{
                    'traceId': traceId,
                    'feature': 'shell_projects',
                    'repository': 'FabricatorShellProjectsRepository',
                    'operation': 'watchShellSnapshot',
                    'source': 'shellSnapshot',
                    'failure': failure.message,
                  },
                );
              },
            );
          },
          onError: (Object error, StackTrace stackTrace) {
            FabricatorLogger.error('repository_watch_error', <String, Object?>{
              'traceId': traceId,
              'feature': 'shell_projects',
              'repository': 'FabricatorShellProjectsRepository',
              'operation': 'watchShellSnapshot',
              'source': 'shellSnapshot',
              'errorType': error.runtimeType.toString(),
              'error': error.toString(),
            });
            controller.addError(error, stackTrace);
          },
        );
      },
      onCancel: () async {
        await submittedBidsSub?.cancel();
        await savedProjectsSub?.cancel();
        await shellSub?.cancel();
      },
    );

    return controller.stream;
  }

  List<FabricatorShellProject> _mergeProjects({
    required List<FabricatorSubmittedBidProject> submittedBids,
    required List<SavedProject> savedProjects,
    required String currentUserId,
  }) {
    final submittedItems = submittedBids
        .map(
          (project) => FabricatorShellProject(
            projectId: project.bidProjectId,
            title: project.title,
            status: project.status,
            location: project.location,
            windowsText: project.windowsText,
            budgetText: project.budgetText,
            estimatesText: project.estimatesText,
            dateText: project.dateText,
            submittedAt: project.submittedAt,
            customerName: project.customerName,
            sizeText: project.sizeText,
            tags: project.tags,
            postedAgoText: project.postedAgoText,
            customerBudgetPkr: project.customerBudgetPkr,
            vendorId: currentUserId,
            source: FabricatorShellProjectSource.submittedBid,
          ),
        )
        .toList(growable: false);

    final savedItems = savedProjects
        .map(
          (project) => FabricatorShellProject(
            projectId: project.designId,
            title: project.title,
            status: project.status,
            location: 'Saved Project',
            windowsText: project.windowsText,
            budgetText: 'PKR 120,000',
            estimatesText: '1 estimate',
            dateText: 'Today',
            customerName: 'Saved estimate',
            sizeText: '—',
            tags: const <String>['Saved'],
            postedAgoText: 'Just now',
            customerBudgetPkr: 0,
            vendorId: '',
            source: FabricatorShellProjectSource.savedProject,
          ),
        )
        .toList(growable: false);

    return <FabricatorShellProject>[...submittedItems, ...savedItems];
  }
}
