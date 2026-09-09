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
  });
  final List<DesignerLibraryDocument> documents;
  final bool loading, signedIn, failed, approved;
  final String query;
  List<DesignerLibraryDocument> get visible =>
      documents.where((row) => row.matches(query, approved)).toList();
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
    () => Future<void>.sync(
      () => _delete(documentId),
    ).whenComplete(() {
      _deletions.remove(documentId);
    }),
  );
  void search(String query) => _filter(query, state.approved);
  void selectApproved(bool approved) => _filter(state.query, approved);
  void _filter(String query, bool approved) => emit(
    DesignerLibraryState(
      documents: state.documents,
      loading: state.loading,
      signedIn: state.signedIn,
      failed: state.failed,
      query: query,
      approved: approved,
    ),
  );
  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
