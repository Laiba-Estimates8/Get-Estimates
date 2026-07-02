import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';
import 'package:app/features/auth/domain/usecases/submit_fabricator_verification_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum FabricatorVerificationStatus { idle, submitting, success, failure }

@immutable
class FabricatorVerificationState {
  const FabricatorVerificationState({required this.status, this.errorMessage});

  const FabricatorVerificationState.initial()
    : this(status: FabricatorVerificationStatus.idle);

  final FabricatorVerificationStatus status;
  final String? errorMessage;

  FabricatorVerificationState copyWith({
    FabricatorVerificationStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FabricatorVerificationState(
      status: status ?? this.status,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class FabricatorVerificationCubit extends Cubit<FabricatorVerificationState> {
  FabricatorVerificationCubit(this._submitVerification)
    : super(const FabricatorVerificationState.initial());

  final SubmitFabricatorVerificationUseCase _submitVerification;

  Future<void> submit(FabricatorVerificationSubmission submission) async {
    emit(
      state.copyWith(
        status: FabricatorVerificationStatus.submitting,
        clearError: true,
      ),
    );
    final result = await _runSubmission(submission);
    result.when(
      success: (_) {
        emit(
          state.copyWith(
            status: FabricatorVerificationStatus.success,
            clearError: true,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            status: FabricatorVerificationStatus.failure,
            errorMessage: failure.message,
          ),
        );
      },
    );
  }

  Future<Result<void>> _runSubmission(
    FabricatorVerificationSubmission submission,
  ) async {
    try {
      await _submitVerification(submission);
      return const Success<void>(null);
    } catch (error) {
      return ResultFailure<void>(
        AuthFailure('Verification could not be submitted: $error'),
      );
    }
  }

  void clearError() {
    emit(
      state.copyWith(
        status: FabricatorVerificationStatus.idle,
        clearError: true,
      ),
    );
  }
}
