import 'dart:async';

import 'package:app/core/result/result.dart';
import 'package:app/features/subscription/domain/entities/fabricator_subscription_view_data.dart';
import 'package:app/features/subscription/domain/usecases/ensure_fabricator_subscription_record_usecase.dart';
import 'package:app/features/subscription/domain/usecases/submit_fabricator_subscription_payment_proof_usecase.dart';
import 'package:app/features/subscription/domain/usecases/update_fabricator_subscription_cancel_preference_usecase.dart';
import 'package:app/features/subscription/domain/usecases/watch_fabricator_subscription_view_data_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class FabricatorSubscriptionState {
  const FabricatorSubscriptionState({
    required this.loading,
    required this.working,
    this.viewData,
    this.error,
    this.hasAttemptedBootstrap = false,
  });

  const FabricatorSubscriptionState.initial()
    : loading = true,
      working = false,
      viewData = null,
      error = null,
      hasAttemptedBootstrap = false;

  final bool loading;
  final bool working;
  final FabricatorSubscriptionViewData? viewData;
  final String? error;
  final bool hasAttemptedBootstrap;

  FabricatorSubscriptionState copyWith({
    bool? loading,
    bool? working,
    FabricatorSubscriptionViewData? viewData,
    String? error,
    bool clearError = false,
    bool? hasAttemptedBootstrap,
  }) {
    return FabricatorSubscriptionState(
      loading: loading ?? this.loading,
      working: working ?? this.working,
      viewData: viewData ?? this.viewData,
      error: clearError ? null : error ?? this.error,
      hasAttemptedBootstrap:
          hasAttemptedBootstrap ?? this.hasAttemptedBootstrap,
    );
  }
}

class FabricatorSubscriptionCubit extends Cubit<FabricatorSubscriptionState> {
  FabricatorSubscriptionCubit(
    this._watchViewData,
    this._ensureRecord,
    this._submitPaymentProof,
    this._updateCancelPreference,
  ) : super(const FabricatorSubscriptionState.initial());

  final WatchFabricatorSubscriptionViewDataUseCase _watchViewData;
  final EnsureFabricatorSubscriptionRecordUseCase _ensureRecord;
  final SubmitFabricatorSubscriptionPaymentProofUseCase _submitPaymentProof;
  final UpdateFabricatorSubscriptionCancelPreferenceUseCase
  _updateCancelPreference;

  StreamSubscription<Result<FabricatorSubscriptionViewData>>? _subscription;

  Future<void> start({bool ensureRecord = false}) async {
    await _subscription?.cancel();
    emit(state.copyWith(loading: true, clearError: true));
    _subscription = _watchViewData().listen((result) {
      result.when(
        success: (viewData) {
          emit(
            state.copyWith(
              loading: false,
              viewData: viewData,
              clearError: true,
            ),
          );
        },
        failure: (failure) {
          emit(state.copyWith(loading: false, error: failure.message));
        },
      );
    });
    if (ensureRecord) {
      await bootstrap();
    }
  }

  Future<Result<void>> bootstrap() async {
    if (state.hasAttemptedBootstrap) {
      return const Success<void>(null);
    }
    final result = await _ensureRecord();
    result.when(
      success: (_) {
        emit(
          state.copyWith(
            hasAttemptedBootstrap: true,
            clearError: true,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            hasAttemptedBootstrap: true,
            error: failure.message,
          ),
        );
      },
    );
    return result;
  }

  Future<Result<void>> submitPaymentProof({
    required String planId,
    required String planLabel,
    required String planInterval,
    required int amountPkr,
    required String payerName,
    required String localImagePath,
  }) async {
    emit(state.copyWith(working: true, clearError: true));
    final result = await _submitPaymentProof(
      planId: planId,
      planLabel: planLabel,
      planInterval: planInterval,
      amountPkr: amountPkr,
      payerName: payerName,
      localImagePath: localImagePath,
    );
    result.when(
      success: (_) {
        emit(state.copyWith(working: false, clearError: true));
      },
      failure: (failure) {
        emit(state.copyWith(working: false, error: failure.message));
      },
    );
    return result;
  }

  Future<Result<void>> updateCancelAtPeriodEnd(bool enabled) async {
    emit(state.copyWith(working: true, clearError: true));
    final result = await _updateCancelPreference(enabled);
    result.when(
      success: (_) {
        emit(state.copyWith(working: false, clearError: true));
      },
      failure: (failure) {
        emit(state.copyWith(working: false, error: failure.message));
      },
    );
    return result;
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
