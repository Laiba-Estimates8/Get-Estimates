import '../../domain/entities/fabricator_verification_record.dart';

class FabricatorVerificationDetailState {
  const FabricatorVerificationDetailState({
    this.isLoading = true,
    this.record,
    this.errorMessage,
    this.isSaving = false,
  });

  final bool isLoading;
  final FabricatorVerificationRecord? record;
  final String? errorMessage;
  final bool isSaving;

  FabricatorVerificationDetailState copyWith({
    bool? isLoading,
    FabricatorVerificationRecord? record,
    String? errorMessage,
    bool? isSaving,
    bool clearError = false,
  }) {
    return FabricatorVerificationDetailState(
      isLoading: isLoading ?? this.isLoading,
      record: record ?? this.record,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isSaving: isSaving ?? this.isSaving,
    );
  }
}
