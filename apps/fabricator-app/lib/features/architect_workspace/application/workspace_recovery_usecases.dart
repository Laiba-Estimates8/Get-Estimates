import '../domain/workspace_recovery.dart';

class InspectWorkspaceConflict {
  const InspectWorkspaceConflict(this.repository);
  final WorkspaceRecoveryRepository repository;
  Future<WorkspaceConflictSummary> call() => repository.inspectConflict();
}

class ResolveWorkspaceConflict {
  const ResolveWorkspaceConflict(this.repository);
  final WorkspaceRecoveryRepository repository;
  Future<void> call(
    WorkspaceConflictSummary summary,
    WorkspaceConflictChoice choice,
  ) => repository.resolveConflict(summary, choice);
}
