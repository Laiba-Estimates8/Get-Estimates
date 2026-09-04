enum WorkspaceConflictChoice { keepDevice, useCloud }

class WorkspaceConflictSummary {
  const WorkspaceConflictSummary({
    required this.localRevision,
    required this.cloudRevision,
    required this.deviceProjects,
    required this.cloudProjects,
  });
  final int localRevision;
  final int cloudRevision;
  final int deviceProjects;
  final int cloudProjects;
}

abstract interface class WorkspaceRecoveryRepository {
  Future<WorkspaceConflictSummary> inspectConflict();
  Future<void> resolveConflict(
    WorkspaceConflictSummary summary,
    WorkspaceConflictChoice choice,
  );
}

class WorkspaceRevisionConflict implements Exception {
  const WorkspaceRevisionConflict();
}
