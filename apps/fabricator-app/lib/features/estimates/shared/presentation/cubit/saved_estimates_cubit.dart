import 'dart:async';

import 'package:app/features/estimates/shared/application/usecases/clear_saved_estimates_glow_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/delete_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/save_saved_estimate_usecase.dart';
import 'package:app/features/estimates/shared/application/usecases/watch_saved_estimates_state_usecase.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimate.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_estimates_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class SavedEstimatesCubitState {
  const SavedEstimatesCubitState({
    this.loading = true,
    this.savedState = const SavedEstimatesStateEntity(),
    this.error,
  });

  final bool loading;
  final SavedEstimatesStateEntity savedState;
  final String? error;

  List<SavedEstimate> get estimates => savedState.estimates;
  bool get showGlow => savedState.showGlow;

  SavedEstimate? findByDesignId(String designId) {
    for (final estimate in estimates) {
      if (estimate.designId == designId) {
        return estimate;
      }
    }
    return null;
  }

  SavedEstimatesCubitState copyWith({
    bool? loading,
    SavedEstimatesStateEntity? savedState,
    String? error,
    bool clearError = false,
  }) {
    return SavedEstimatesCubitState(
      loading: loading ?? this.loading,
      savedState: savedState ?? this.savedState,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class SavedEstimatesCubit extends Cubit<SavedEstimatesCubitState> {
  SavedEstimatesCubit(
    this._watchState,
    this._saveEstimate,
    this._deleteEstimate,
    this._clearGlow,
  ) : super(const SavedEstimatesCubitState()) {
    _subscription = _watchState().listen(
      (savedState) {
        emit(
          state.copyWith(
            loading: false,
            savedState: savedState,
            clearError: true,
          ),
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        emit(state.copyWith(loading: false, error: '$error'));
      },
    );
  }

  final WatchSavedEstimatesStateUseCase _watchState;
  final SaveSavedEstimateUseCase _saveEstimate;
  final DeleteSavedEstimateUseCase _deleteEstimate;
  final ClearSavedEstimatesGlowUseCase _clearGlow;

  late final StreamSubscription<SavedEstimatesStateEntity> _subscription;

  Future<void> saveEstimate(
    EstimateDraft draft, {
    bool triggerGlow = true,
  }) async {
    await _saveEstimate(draft, triggerGlow: triggerGlow);
  }

  Future<bool> deleteEstimateByDesignId(String designId) {
    return _deleteEstimate(designId);
  }

  Future<void> clearGlow() {
    return _clearGlow();
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
