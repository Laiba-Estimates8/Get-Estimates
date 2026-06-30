import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/reviewer_context.dart';
import '../../domain/usecases/approve_fabricator_usecase.dart';
import '../../domain/usecases/get_fabricator_verification_detail_usecase.dart';
import '../../domain/usecases/reject_fabricator_usecase.dart';
import 'fabricator_verification_detail_state.dart';

class FabricatorVerificationDetailCubit
    extends Cubit<FabricatorVerificationDetailState> {
  FabricatorVerificationDetailCubit({
    required GetFabricatorVerificationDetailUseCase getDetailUseCase,
    required ApproveFabricatorUseCase approveUseCase,
    required RejectFabricatorUseCase rejectUseCase,
  }) : _getDetailUseCase = getDetailUseCase,
       _approveUseCase = approveUseCase,
       _rejectUseCase = rejectUseCase,
       super(const FabricatorVerificationDetailState());

  final GetFabricatorVerificationDetailUseCase _getDetailUseCase;
  final ApproveFabricatorUseCase _approveUseCase;
  final RejectFabricatorUseCase _rejectUseCase;

  Future<void> load(String uid) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final record = await _getDetailUseCase(uid);
      emit(state.copyWith(isLoading: false, record: record, clearError: true));
    } catch (error) {
      emit(state.copyWith(isLoading: false, errorMessage: error.toString()));
    }
  }

  Future<void> approve(String uid, ReviewerContext reviewerContext) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _approveUseCase(uid, reviewerContext);
      await load(uid);
      emit(state.copyWith(isSaving: false));
    } catch (error) {
      emit(state.copyWith(isSaving: false, errorMessage: error.toString()));
    }
  }

  Future<void> reject(
    String uid,
    ReviewerContext reviewerContext, {
    String? reason,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _rejectUseCase(uid, reviewerContext, reason: reason);
      await load(uid);
      emit(state.copyWith(isSaving: false));
    } catch (error) {
      emit(state.copyWith(isSaving: false, errorMessage: error.toString()));
    }
  }
}
