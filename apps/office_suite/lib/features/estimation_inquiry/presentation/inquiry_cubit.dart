import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/inquiry.dart';

class InquiryState {
  const InquiryState({this.inquiry, this.saving = false, this.error});
  final EstimationInquiry? inquiry;
  final bool saving;
  final String? error;
}

class InquiryCubit extends Cubit<InquiryState> {
  InquiryCubit(this.id, InquiryRepository repository)
    : update = UpdateInquiry(repository),
      super(const InquiryState()) {
    subscription = repository
        .watch(id)
        .listen(
          (value) => emit(InquiryState(inquiry: value, saving: state.saving)),
          onError: (_) => emit(
            InquiryState(
              inquiry: state.inquiry,
              error: 'Could not load inquiry.',
            ),
          ),
        );
  }
  final String id;
  final UpdateInquiry update;
  late final StreamSubscription<EstimationInquiry?> subscription;
  Future<void> save(String stage, DateTime? visitAt) async {
    if (state.saving) return;
    emit(InquiryState(inquiry: state.inquiry, saving: true));
    try {
      await update(id, stage, visitAt);
      if (!isClosed) emit(InquiryState(inquiry: state.inquiry));
    } catch (_) {
      if (!isClosed) {
        emit(
          InquiryState(
            inquiry: state.inquiry,
            error:
                'Update failed. Check your support permissions, assigned staff and visit time.',
          ),
        );
      }
    }
  }

  @override
  Future<void> close() async {
    await subscription.cancel();
    return super.close();
  }
}
