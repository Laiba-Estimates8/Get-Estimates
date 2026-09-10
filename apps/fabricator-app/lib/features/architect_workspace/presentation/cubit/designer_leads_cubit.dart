import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/architect_inquiry.dart';

class DesignerLeadsState {
  const DesignerLeadsState({
    this.items = const [],
    this.query = '',
    this.loading = true,
    this.failed = false,
  });
  final List<ArchitectInquiry> items;
  final String query;
  final bool loading, failed;
  List<ArchitectInquiry> get visible => items
      .where(
        (lead) =>
            '${lead.homeownerName} ${lead.projectTitle} ${lead.projectType} ${lead.location}'
                .toLowerCase()
                .contains(query.trim().toLowerCase()),
      )
      .toList();
}

class DesignerLeadsCubit extends Cubit<DesignerLeadsState> {
  DesignerLeadsCubit(WatchDesignerInquiries watch)
    : super(const DesignerLeadsState()) {
    _subscription = watch().listen(
      (rows) => emit(
        DesignerLeadsState(items: rows, query: state.query, loading: false),
      ),
      onError: (Object _) {
        emit(
          DesignerLeadsState(
            items: state.items,
            query: state.query,
            loading: false,
            failed: true,
          ),
        );
      },
    );
  }
  late final StreamSubscription<List<ArchitectInquiry>> _subscription;
  void search(String query) => emit(
    DesignerLeadsState(
      items: state.items,
      query: query,
      loading: state.loading,
      failed: state.failed,
    ),
  );
  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
