import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/designer_library.dart';

class DesignerLibraryState {
  const DesignerLibraryState({
    this.documents = const [],
    this.loading = true,
    this.signedIn = true,
    this.failed = false,
    this.query = '',
    this.approved = false,
    this.rejected = false,
  });
  final List<DesignerLibraryDocument> documents;
  final bool loading, signedIn, failed, approved, rejected;
  final String query;
  List<DesignerLibraryDocument> get visible => documents
      .where((row) => row.matches(query, approved, rejected: rejected))
      .toList();
}

class DesignerLibraryCubit extends Cubit<DesignerLibraryState> {
  DesignerLibraryCubit(WatchDesignerLibrary watch)
    : _delete = DeleteDesignerDraft(watch.repository),
      super(const DesignerLibraryState()) {
    _subscription = watch().listen(
      (rows) {
        emit(
          DesignerLibraryState(
            documents: rows ?? [],
            loading: false,
            signedIn: rows != null,
            query: state.query,
            approved: state.approved,
            rejected: state.rejected,
          ),
        );
      },
      onError: (Object _) {
        emit(
          DesignerLibraryState(
            documents: state.documents,
            loading: false,
            failed: true,
            query: state.query,
            approved: state.approved,
            rejected: state.rejected,
          ),
        );
      },
    );
  }
  late final StreamSubscription<List<DesignerLibraryDocument>?> _subscription;
  final DeleteDesignerDraft _delete;
  final Map<String, Future<void>> _deletions = {};
  Future<void> deleteDraft(String documentId) => _deletions.putIfAbsent(
    documentId,
    () => Future<void>.sync(() => _delete(documentId)).whenComplete(() {
      _deletions.remove(documentId);
    }),
  );
  void search(String query) => _filter(query, state.approved, state.rejected);
  void selectApproved(bool approved) => _filter(state.query, approved, false);
  void selectStatus(String status) =>
      _filter(state.query, status == 'approved', status == 'rejected');
  void _filter(String query, bool approved, bool rejected) => emit(
    DesignerLibraryState(
      documents: state.documents,
      loading: state.loading,
      signedIn: state.signedIn,
      failed: state.failed,
      query: query,
      approved: approved,
      rejected: rejected,
    ),
  );
  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
