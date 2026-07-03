import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/auth/application/models/selected_verification_license.dart';
import 'package:app/features/auth/application/usecases/validate_verification_license_usecase.dart';
import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';
import 'package:app/features/auth/domain/usecases/clear_fabricator_verification_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/submit_fabricator_verification_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

enum FabricatorVerificationStatus { idle, submitting, success, failure }

@immutable
class FabricatorVerificationState {
  const FabricatorVerificationState({
    required this.status,
    required this.licenseLabel,
    required this.isPickingLicense,
    this.selectedLicense,
    this.errorMessage,
  });

  const FabricatorVerificationState.initial()
    : this(
        status: FabricatorVerificationStatus.idle,
        licenseLabel: 'JPG, PNG (Max 5MB)',
        isPickingLicense: false,
      );

  final FabricatorVerificationStatus status;
  final String licenseLabel;
  final bool isPickingLicense;
  final SelectedVerificationLicense? selectedLicense;
  final String? errorMessage;

  bool get isSubmitting => status == FabricatorVerificationStatus.submitting;
  bool get hasSelectedLicense => selectedLicense != null;

  FabricatorVerificationState copyWith({
    FabricatorVerificationStatus? status,
    String? licenseLabel,
    bool? isPickingLicense,
    SelectedVerificationLicense? selectedLicense,
    bool clearSelectedLicense = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FabricatorVerificationState(
      status: status ?? this.status,
      licenseLabel: licenseLabel ?? this.licenseLabel,
      isPickingLicense: isPickingLicense ?? this.isPickingLicense,
      selectedLicense: clearSelectedLicense
          ? null
          : selectedLicense ?? this.selectedLicense,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class FabricatorVerificationCubit extends Cubit<FabricatorVerificationState> {
  FabricatorVerificationCubit(
    this._submitVerification,
    this._validateVerificationLicense, {
    required ClearFabricatorVerificationDraftUseCase clearDraft,
    ImagePicker? imagePicker,
  }) : _imagePicker = imagePicker ?? ImagePicker(),
       _clearDraft = clearDraft,
       super(const FabricatorVerificationState.initial());

  final SubmitFabricatorVerificationUseCase _submitVerification;
  final ValidateVerificationLicenseUseCase _validateVerificationLicense;
  final ImagePicker _imagePicker;
  final ClearFabricatorVerificationDraftUseCase _clearDraft;

  Future<void> pickCompanyLicense() async {
    if (state.isPickingLicense || state.isSubmitting) return;
    emit(state.copyWith(isPickingLicense: true, clearError: true));
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
      );
      if (picked == null) {
        emit(state.copyWith(isPickingLicense: false));
        return;
      }
      final validation = _validateVerificationLicense(
        filePath: picked.path,
        fileName: picked.name,
        byteLength: await picked.length(),
      );
      validation.when(
        success: (license) {
          emit(
            state.copyWith(
              isPickingLicense: false,
              selectedLicense: license,
              licenseLabel: license.fileName,
              clearError: true,
            ),
          );
        },
        failure: (failure) {
          emit(
            state.copyWith(
              isPickingLicense: false,
              errorMessage: failure.message,
            ),
          );
        },
      );
    } catch (_) {
      emit(
        state.copyWith(
          isPickingLicense: false,
          errorMessage: 'Could not pick company license. Please try again.',
        ),
      );
    }
  }

  Future<void> submit(FabricatorVerificationSubmission submission) async {
    emit(
      state.copyWith(
        status: FabricatorVerificationStatus.submitting,
        clearError: true,
      ),
    );
    final result = await _runSubmission(submission);
    if (result is Success<void>) {
      await _clearDraft();
      emit(
        state.copyWith(
          status: FabricatorVerificationStatus.success,
          clearError: true,
        ),
      );
      return;
    }
    final failure = (result as ResultFailure<void>).error;
    emit(
      state.copyWith(
        status: FabricatorVerificationStatus.failure,
        errorMessage: failure.message,
      ),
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

  void restoreSelectedLicense(SelectedVerificationLicense? license) {
    emit(
      state.copyWith(
        selectedLicense: license,
        clearSelectedLicense: license == null,
        licenseLabel: license?.fileName ?? 'JPG, PNG (Max 5MB)',
        clearError: true,
      ),
    );
  }
}
