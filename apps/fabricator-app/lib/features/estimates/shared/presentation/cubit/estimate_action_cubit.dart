import 'package:app/features/estimates/shared/application/usecases/delete_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/publish_saved_project_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_estimate_with_side_effects_usecase.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum EstimateActionStatus {
  idle,
  saving,
  publishing,
  deleting,
  success,
  failure,
}

@immutable
class EstimateActionState {
  const EstimateActionState({
    required this.status,
    this.errorMessage,
    this.successMessage,
  });

  const EstimateActionState.initial() : this(status: EstimateActionStatus.idle);

  final EstimateActionStatus status;
  final String? errorMessage;
  final String? successMessage;

  EstimateActionState copyWith({
    EstimateActionStatus? status,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return EstimateActionState(
      status: status ?? this.status,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      successMessage: clearSuccess
          ? null
          : successMessage ?? this.successMessage,
    );
  }
}

class EstimateActionCubit extends Cubit<EstimateActionState> {
  EstimateActionCubit(
    this._saveEstimateWithSideEffects,
    this._publishSavedProject,
    this._deleteSavedEstimate,
  ) : super(const EstimateActionState.initial());

  final SaveEstimateWithSideEffectsUseCase _saveEstimateWithSideEffects;
  final PublishSavedProjectUseCase _publishSavedProject;
  final DeleteSavedEstimateUseCase _deleteSavedEstimate;

  bool get _busy =>
      state.status == EstimateActionStatus.saving ||
      state.status == EstimateActionStatus.publishing ||
      state.status == EstimateActionStatus.deleting;

  Future<bool> saveEstimate(
    EstimateDraft draft, {
    required double total,
    bool triggerGlow = true,
    String? successMessage,
  }) async {
    if (_busy) return false;
    emit(
      state.copyWith(
        status: EstimateActionStatus.saving,
        clearError: true,
        clearSuccess: true,
      ),
    );
    try {
      await _saveEstimateWithSideEffects(
        draft,
        total: total,
        triggerGlow: triggerGlow,
      );
      emit(
        state.copyWith(
          status: EstimateActionStatus.success,
          successMessage: successMessage,
          clearError: true,
        ),
      );
      return true;
    } catch (error) {
      emit(
        state.copyWith(
          status: EstimateActionStatus.failure,
          errorMessage: '$error',
          clearSuccess: true,
        ),
      );
      return false;
    }
  }

  Future<bool> publishProject({
    required EstimateDraft draft,
    required double total,
    required SavedProject project,
    String? successMessage,
  }) async {
    if (_busy) return false;
    emit(
      state.copyWith(
        status: EstimateActionStatus.publishing,
        clearError: true,
        clearSuccess: true,
      ),
    );
    try {
      await _saveEstimateWithSideEffects(
        draft,
        total: total,
        triggerGlow: false,
      );
      await _publishSavedProject(project);
      emit(
        state.copyWith(
          status: EstimateActionStatus.success,
          successMessage: successMessage,
          clearError: true,
        ),
      );
      return true;
    } catch (error) {
      emit(
        state.copyWith(
          status: EstimateActionStatus.failure,
          errorMessage: '$error',
          clearSuccess: true,
        ),
      );
      return false;
    }
  }

  Future<bool> deleteEstimateByDesignId(
    String designId, {
    String? successMessage,
    String? notFoundMessage,
  }) async {
    if (_busy) return false;
    emit(
      state.copyWith(
        status: EstimateActionStatus.deleting,
        clearError: true,
        clearSuccess: true,
      ),
    );
    try {
      final deleted = await _deleteSavedEstimate(designId);
      if (!deleted) {
        emit(
          state.copyWith(
            status: EstimateActionStatus.failure,
            errorMessage: notFoundMessage ?? 'Estimate not found.',
            clearSuccess: true,
          ),
        );
        return false;
      }
      emit(
        state.copyWith(
          status: EstimateActionStatus.success,
          successMessage: successMessage,
          clearError: true,
        ),
      );
      return true;
    } catch (error) {
      emit(
        state.copyWith(
          status: EstimateActionStatus.failure,
          errorMessage: '$error',
          clearSuccess: true,
        ),
      );
      return false;
    }
  }

  void clearFeedback() {
    emit(
      state.copyWith(
        status: EstimateActionStatus.idle,
        clearError: true,
        clearSuccess: true,
      ),
    );
  }
}
