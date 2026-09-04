import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../application/project_upload_use_cases.dart';
import '../../domain/project_uploads.dart';

class ProjectUploadState {
  const ProjectUploadState({this.pending = const [], this.error});
  final List<PendingProjectUpload> pending;
  final String? error;
}

class ProjectUploadCubit extends Cubit<ProjectUploadState> {
  ProjectUploadCubit(this.actions) : super(const ProjectUploadState()) {
    _subscription = actions.watch().listen(
      (pending) {
        if (!isClosed) emit(ProjectUploadState(pending: pending));
      },
      onError: (Object error) {
        if (!isClosed) {
          emit(
            ProjectUploadState(pending: state.pending, error: error.toString()),
          );
        }
      },
    );
  }
  final ProjectUploadUseCases actions;
  String captureSession() => actions.captureSession();
  late final StreamSubscription<List<PendingProjectUpload>> _subscription;
  Future<void> queue(ProjectUploadDraft draft) => actions.queue(draft);
  Future<void> retry(String id) => _command(() => actions.retry(id));
  Future<void> discard(String id) => _command(() => actions.discard(id));
  Future<void> _command(Future<void> Function() command) async {
    try {
      await command();
    } catch (error) {
      if (!isClosed) {
        emit(
          ProjectUploadState(pending: state.pending, error: error.toString()),
        );
      }
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
