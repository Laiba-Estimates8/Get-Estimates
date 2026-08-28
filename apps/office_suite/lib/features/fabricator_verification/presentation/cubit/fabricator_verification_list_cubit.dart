import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/reviewer_context.dart';
import '../../domain/usecases/approve_fabricator_usecase.dart';
import '../../domain/usecases/delete_fabricator_usecase.dart';
import '../../domain/usecases/reject_fabricator_usecase.dart';
import '../../domain/usecases/watch_fabricator_verifications_usecase.dart';
import 'fabricator_verification_list_state.dart';

class FabricatorVerificationListCubit
    extends Cubit<FabricatorVerificationListState> {
  FabricatorVerificationListCubit({
    required WatchFabricatorVerificationsUseCase watchUseCase,
    required ApproveFabricatorUseCase approveUseCase,
    required RejectFabricatorUseCase rejectUseCase,
    required DeleteFabricatorUseCase deleteUseCase,
  }) : _watchUseCase = watchUseCase,
       _approveUseCase = approveUseCase,
       _rejectUseCase = rejectUseCase,
       _deleteUseCase = deleteUseCase,
       super(const FabricatorVerificationListState());

  final WatchFabricatorVerificationsUseCase _watchUseCase;
  final ApproveFabricatorUseCase _approveUseCase;
  final RejectFabricatorUseCase _rejectUseCase;
  final DeleteFabricatorUseCase _deleteUseCase;

  StreamSubscription? _subscription;

  void subscribe() {
    emit(state.copyWith(isLoading: true, clearError: true));
    _subscription?.cancel();
    _subscription = _watchUseCase().listen(
      (items) {
        emit(
          state.copyWith(
            isLoading: false,
            items: items,
            clearError: true,
            clearActionUid: true,
          ),
        );
      },
      onError: (Object error) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: error.toString(),
            clearActionUid: true,
          ),
        );
      },
    );
  }

  Future<void> approve(String uid, ReviewerContext reviewerContext) async {
    emit(state.copyWith(actionUid: uid, clearError: true));
    try {
      await _approveUseCase(uid, reviewerContext);
      emit(state.copyWith(clearActionUid: true));
    } catch (error) {
      emit(
        state.copyWith(errorMessage: error.toString(), clearActionUid: true),
      );
    }
  }

  Future<void> reject(
    String uid,
    ReviewerContext reviewerContext, {
    String? reason,
  }) async {
    emit(state.copyWith(actionUid: uid, clearError: true));
    try {
      await _rejectUseCase(uid, reviewerContext, reason: reason);
      emit(state.copyWith(clearActionUid: true));
    } catch (error) {
      emit(
        state.copyWith(errorMessage: error.toString(), clearActionUid: true),
      );
    }
  }

  Future<bool> delete(String uid) async {
    emit(state.copyWith(actionUid: uid, clearError: true));
    try {
      await _deleteUseCase(uid);
      emit(state.copyWith(clearActionUid: true));
      return true;
    } catch (error) {
      emit(
        state.copyWith(errorMessage: error.toString(), clearActionUid: true),
      );
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
