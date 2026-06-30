import '../../domain/entities/fabricator_verification_record.dart';

class FabricatorVerificationListState {
  const FabricatorVerificationListState({
    this.isLoading = true,
    this.items = const [],
    this.errorMessage,
    this.actionUid,
  });

  final bool isLoading;
  final List<FabricatorVerificationRecord> items;
  final String? errorMessage;
  final String? actionUid;

  FabricatorVerificationListState copyWith({
    bool? isLoading,
    List<FabricatorVerificationRecord>? items,
    String? errorMessage,
    String? actionUid,
    bool clearError = false,
    bool clearActionUid = false,
  }) {
    return FabricatorVerificationListState(
      isLoading: isLoading ?? this.isLoading,
      items: items ?? this.items,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      actionUid: clearActionUid ? null : (actionUid ?? this.actionUid),
    );
  }
}
