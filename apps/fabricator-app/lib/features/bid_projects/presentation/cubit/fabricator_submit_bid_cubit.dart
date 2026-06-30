import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/usecases/load_bid_project_context_usecase.dart';
import 'package:app/features/bid_projects/domain/usecases/submit_bid_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class FabricatorSubmitBidState {
  const FabricatorSubmitBidState({
    required this.loading,
    required this.submitting,
    this.context,
    this.readOnly = false,
    this.error,
    this.successMessage,
  });

  const FabricatorSubmitBidState.initial()
    : loading = true,
      submitting = false,
      context = null,
      readOnly = false,
      error = null,
      successMessage = null;

  final bool loading;
  final bool submitting;
  final FabricatorBidProjectContext? context;
  final bool readOnly;
  final String? error;
  final String? successMessage;

  FabricatorSubmitBidState copyWith({
    bool? loading,
    bool? submitting,
    FabricatorBidProjectContext? context,
    bool? readOnly,
    String? error,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return FabricatorSubmitBidState(
      loading: loading ?? this.loading,
      submitting: submitting ?? this.submitting,
      context: context ?? this.context,
      readOnly: readOnly ?? this.readOnly,
      error: clearError ? null : error ?? this.error,
      successMessage: clearSuccess
          ? null
          : successMessage ?? this.successMessage,
    );
  }
}

class FabricatorSubmitBidCubit extends Cubit<FabricatorSubmitBidState> {
  FabricatorSubmitBidCubit(
    this._loadBidProjectContext,
    this._submitBid,
  ) : super(const FabricatorSubmitBidState.initial());

  final LoadBidProjectContextUseCase _loadBidProjectContext;
  final SubmitBidUseCase _submitBid;

  Future<void> load({
    required String projectId,
    required bool readOnly,
  }) async {
    emit(
      state.copyWith(
        loading: true,
        readOnly: readOnly,
        clearError: true,
        clearSuccess: true,
      ),
    );
    try {
      final context = await _loadBidProjectContext(projectId);
      emit(
        state.copyWith(
          loading: false,
          context: context,
          readOnly: readOnly || context.hasExistingResponse,
          clearError: true,
        ),
      );
    } catch (error) {
      emit(state.copyWith(loading: false, error: '$error'));
    }
  }

  Future<void> submit({
    required String projectId,
    required int customerBudget,
    required int quotationAmount,
    required String proposalText,
  }) async {
    emit(
      state.copyWith(
        submitting: true,
        clearError: true,
        clearSuccess: true,
      ),
    );
    try {
      await _submitBid(
        projectId: projectId,
        customerBudget: customerBudget,
        quotationAmount: quotationAmount,
        proposalText: proposalText,
      );
      final refreshed = await _loadBidProjectContext(projectId);
      emit(
        state.copyWith(
          submitting: false,
          context: refreshed,
          readOnly: true,
          successMessage: 'Bid submitted successfully.',
        ),
      );
    } catch (error) {
      emit(state.copyWith(submitting: false, error: '$error'));
    }
  }
}
