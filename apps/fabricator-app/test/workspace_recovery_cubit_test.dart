import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/architect_workspace/application/workspace_recovery_usecases.dart';
import 'package:app/features/architect_workspace/domain/workspace_recovery.dart';
import 'package:app/features/architect_workspace/presentation/cubit/workspace_recovery_cubit.dart';

class FakeRecovery implements WorkspaceRecoveryRepository {
  final summary = const WorkspaceConflictSummary(
    localRevision: 1,
    cloudRevision: 2,
    deviceProjects: 3,
    cloudProjects: 4,
  );
  WorkspaceConflictChoice? choice;
  bool fail = false;
  Completer<WorkspaceConflictSummary>? waiting;
  @override
  Future<WorkspaceConflictSummary> inspectConflict() async =>
      waiting == null ? summary : await waiting!.future;
  @override
  Future<void> resolveConflict(
    WorkspaceConflictSummary summary,
    WorkspaceConflictChoice choice,
  ) async {
    if (fail) throw const WorkspaceRevisionConflict();
    this.choice = choice;
  }
}

void main() {
  test('both explicit choices resolve the reviewed version', () async {
    for (final choice in WorkspaceConflictChoice.values) {
      final repository = FakeRecovery();
      final cubit = WorkspaceRecoveryCubit(
        InspectWorkspaceConflict(repository),
        ResolveWorkspaceConflict(repository),
      );
      await cubit.choose(choice);
      expect(repository.choice, isNull);
      await cubit.review();
      expect(cubit.state.summary?.cloudProjects, 4);
      await cubit.choose(choice);
      expect(repository.choice, choice);
      expect(cubit.state.error, isNull);
      await cubit.close();
    }
  });
  test('a revision conflict requires another review', () async {
    final repository = FakeRecovery()..fail = true;
    final cubit = WorkspaceRecoveryCubit(
      InspectWorkspaceConflict(repository),
      ResolveWorkspaceConflict(repository),
    );
    await cubit.review();
    await cubit.choose(WorkspaceConflictChoice.keepDevice);
    expect(cubit.state.error, isNotNull);
    expect(cubit.state.summary, isNull);
    await cubit.close();
  });
  test('closing while loading does not emit after disposal', () async {
    final repository = FakeRecovery()
      ..waiting = Completer<WorkspaceConflictSummary>();
    final cubit = WorkspaceRecoveryCubit(
      InspectWorkspaceConflict(repository),
      ResolveWorkspaceConflict(repository),
    );
    final load = cubit.review();
    await cubit.close();
    repository.waiting!.complete(repository.summary);
    await load;
  });
}
