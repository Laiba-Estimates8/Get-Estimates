import 'package:flutter_bloc/flutter_bloc.dart';
import '../../application/workspace_recovery_usecases.dart';
import '../../domain/workspace_recovery.dart';

class WorkspaceRecoveryState {
  const WorkspaceRecoveryState({this.busy = false, this.summary, this.error});
  final bool busy;
  final WorkspaceConflictSummary? summary;
  final String? error;
}

class WorkspaceRecoveryCubit extends Cubit<WorkspaceRecoveryState> {
  WorkspaceRecoveryCubit(this.inspect, this.resolve)
    : super(const WorkspaceRecoveryState());
  final InspectWorkspaceConflict inspect;
  final ResolveWorkspaceConflict resolve;

  Future<void> review() async {
    if (state.busy) return;
    emit(const WorkspaceRecoveryState(busy: true));
    try {
      final summary = await inspect();
      if (!isClosed) emit(WorkspaceRecoveryState(summary: summary));
    } catch (_) {
      if (!isClosed) {
        emit(
          const WorkspaceRecoveryState(
            error:
                'Could not load the cloud version. Check your connection and retry.',
          ),
        );
      }
    }
  }

  Future<void> choose(WorkspaceConflictChoice choice) async {
    final summary = state.summary;
    if (summary == null || state.busy) return;
    emit(WorkspaceRecoveryState(busy: true, summary: summary));
    try {
      await resolve(summary, choice);
      if (!isClosed) emit(const WorkspaceRecoveryState());
    } catch (_) {
      if (!isClosed) {
        emit(
          const WorkspaceRecoveryState(
            error:
                'The workspace changed again or could not sync. Review the latest versions before choosing.',
          ),
        );
      }
    }
  }
}
