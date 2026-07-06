import 'package:app/features/auth/application/use_cases/complete_homeowner_guest_profile_use_case.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum HomeownerGuestProfileCompletionStatus {
  idle,
  submitting,
  success,
  failure,
}

@immutable
class HomeownerGuestProfileCompletionState {
  const HomeownerGuestProfileCompletionState({
    required this.status,
    this.errorMessage,
    this.resolution,
  });

  const HomeownerGuestProfileCompletionState.initial()
    : this(status: HomeownerGuestProfileCompletionStatus.idle);

  final HomeownerGuestProfileCompletionStatus status;
  final String? errorMessage;
  final OtpAuthResolution? resolution;

  bool get isLoading =>
      status == HomeownerGuestProfileCompletionStatus.submitting;

  HomeownerGuestProfileCompletionState copyWith({
    HomeownerGuestProfileCompletionStatus? status,
    String? errorMessage,
    bool clearError = false,
    OtpAuthResolution? resolution,
    bool clearResolution = false,
  }) {
    return HomeownerGuestProfileCompletionState(
      status: status ?? this.status,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      resolution: clearResolution ? null : resolution ?? this.resolution,
    );
  }
}

class HomeownerGuestProfileCompletionCubit
    extends Cubit<HomeownerGuestProfileCompletionState> {
  HomeownerGuestProfileCompletionCubit(this._completeProfile)
    : super(const HomeownerGuestProfileCompletionState.initial());

  final CompleteHomeownerGuestProfileUseCase _completeProfile;

  Future<void> submit({
    required String phoneNumber,
    required String fullName,
    required String city,
  }) async {
    emit(
      state.copyWith(
        status: HomeownerGuestProfileCompletionStatus.submitting,
        clearError: true,
        clearResolution: true,
      ),
    );
    try {
      final resolution = await _completeProfile(
        phoneNumber: phoneNumber,
        fullName: fullName,
        city: city,
      );
      emit(
        state.copyWith(
          status: HomeownerGuestProfileCompletionStatus.success,
          resolution: resolution,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: HomeownerGuestProfileCompletionStatus.failure,
          errorMessage: error.toString().replaceFirst('Exception: ', '').trim(),
          clearResolution: true,
        ),
      );
    }
  }

  void clearTransientState() {
    emit(
      state.copyWith(
        status: HomeownerGuestProfileCompletionStatus.idle,
        clearError: true,
        clearResolution: true,
      ),
    );
  }
}
