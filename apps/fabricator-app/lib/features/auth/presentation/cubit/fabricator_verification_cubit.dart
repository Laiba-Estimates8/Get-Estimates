import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/auth/application/models/selected_verification_license.dart';
import 'package:app/features/auth/application/usecases/validate_verification_license_usecase.dart';
import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';
import 'package:app/features/auth/domain/usecases/clear_fabricator_verification_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/submit_fabricator_verification_usecase.dart';
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum FabricatorVerificationStatus { idle, submitting, success, failure }

@immutable
class FabricatorVerificationState {
  const FabricatorVerificationState({
    required this.status,
    required this.licenseLabel,
    required this.isPickingLicense,
    this.selectedLicenses = const <SelectedVerificationLicense>[],
    this.errorMessage,
  });

  const FabricatorVerificationState.initial()
    : this(
        status: FabricatorVerificationStatus.idle,
        licenseLabel: 'PDF, JPG, PNG (Max 5MB each)',
        isPickingLicense: false,
      );

  final FabricatorVerificationStatus status;
  final String licenseLabel;
  final bool isPickingLicense;
  final List<SelectedVerificationLicense> selectedLicenses;
  final String? errorMessage;

  bool get isSubmitting => status == FabricatorVerificationStatus.submitting;
  bool get hasSelectedLicense => selectedLicenses.isNotEmpty;

  FabricatorVerificationState copyWith({
    FabricatorVerificationStatus? status,
    String? licenseLabel,
    bool? isPickingLicense,
    List<SelectedVerificationLicense>? selectedLicenses,
    bool clearSelectedLicense = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FabricatorVerificationState(
      status: status ?? this.status,
      licenseLabel: licenseLabel ?? this.licenseLabel,
      isPickingLicense: isPickingLicense ?? this.isPickingLicense,
      selectedLicenses: clearSelectedLicense
          ? const <SelectedVerificationLicense>[]
          : selectedLicenses ?? this.selectedLicenses,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class FabricatorVerificationCubit extends Cubit<FabricatorVerificationState> {
  FabricatorVerificationCubit(
    this._submitVerification,
    this._validateVerificationLicense, {
    required ClearFabricatorVerificationDraftUseCase clearDraft,
    Future<List<XFile>> Function()? pickFiles,
  }) : _pickFiles = pickFiles ?? _pickRegistrationDocuments,
       _clearDraft = clearDraft,
       super(const FabricatorVerificationState.initial());

  final SubmitFabricatorVerificationUseCase _submitVerification;
  final ValidateVerificationLicenseUseCase _validateVerificationLicense;
  final Future<List<XFile>> Function() _pickFiles;
  final ClearFabricatorVerificationDraftUseCase _clearDraft;

  Future<void> pickCompanyLicense() async {
    if (state.isPickingLicense || state.isSubmitting) return;
    emit(state.copyWith(isPickingLicense: true, clearError: true));
    try {
      final picked = await _pickFiles();
      if (picked.isEmpty) {
        emit(state.copyWith(isPickingLicense: false));
        return;
      }
      final selected = <SelectedVerificationLicense>[...state.selectedLicenses];
      for (final file in picked) {
        final path = file.path;
        if (path.trim().isEmpty) {
          emit(
            state.copyWith(
              isPickingLicense: false,
              errorMessage:
                  'Could not read one selected file. Please try again.',
            ),
          );
          return;
        }
        final validation = _validateVerificationLicense(
          filePath: path,
          fileName: file.name,
          byteLength: await file.length(),
        );
        if (validation is ResultFailure<SelectedVerificationLicense>) {
          emit(
            state.copyWith(
              isPickingLicense: false,
              errorMessage: validation.error.message,
            ),
          );
          return;
        }
        final document =
            (validation as Success<SelectedVerificationLicense>).value;
        final alreadySelected = selected.any(
          (existing) => existing.filePath == document.filePath,
        );
        if (!alreadySelected) {
          selected.add(document);
        }
      }
      emit(
        state.copyWith(
          isPickingLicense: false,
          selectedLicenses: List.unmodifiable(selected),
          licenseLabel: _labelForSelectedDocuments(selected),
          clearError: true,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isPickingLicense: false,
          errorMessage:
              'Could not pick registration documents. Please try again.',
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

  void restoreSelectedLicenses(List<SelectedVerificationLicense> licenses) {
    emit(
      state.copyWith(
        selectedLicenses: List.unmodifiable(licenses),
        clearSelectedLicense: licenses.isEmpty,
        licenseLabel: licenses.isEmpty
            ? 'PDF, JPG, PNG (Max 5MB each)'
            : _labelForSelectedDocuments(licenses),
        clearError: true,
      ),
    );
  }

  void removeSelectedLicense(String filePath) {
    final next = state.selectedLicenses
        .where((license) => license.filePath != filePath)
        .toList(growable: false);
    restoreSelectedLicenses(next);
  }

  static String _labelForSelectedDocuments(
    List<SelectedVerificationLicense> documents,
  ) {
    if (documents.isEmpty) return 'PDF, JPG, PNG (Max 5MB each)';
    if (documents.length == 1) return documents.first.fileName;
    return '${documents.length} files selected';
  }

  static Future<List<XFile>> _pickRegistrationDocuments() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['pdf', 'jpg', 'jpeg', 'png'],
    );
    return files
        .where((file) => file.path?.trim().isNotEmpty == true)
        .map((file) => XFile(file.path!, name: file.name))
        .toList(growable: false);
  }
}
