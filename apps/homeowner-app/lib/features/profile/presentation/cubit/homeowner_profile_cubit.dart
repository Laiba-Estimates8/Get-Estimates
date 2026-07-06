import 'dart:async';

import 'package:app/features/profile/data/repositories/homeowner_profile_repository.dart';
import 'package:app/features/profile/domain/entities/homeowner_profile_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class HomeownerProfileState {
  const HomeownerProfileState({
    required this.loading,
    required this.processing,
    this.profile,
    this.error,
  });

  const HomeownerProfileState.initial()
    : loading = true,
      processing = false,
      profile = null,
      error = null;

  final bool loading;
  final bool processing;
  final HomeownerProfileData? profile;
  final String? error;

  HomeownerProfileState copyWith({
    bool? loading,
    bool? processing,
    HomeownerProfileData? profile,
    String? error,
    bool clearError = false,
  }) {
    return HomeownerProfileState(
      loading: loading ?? this.loading,
      processing: processing ?? this.processing,
      profile: profile ?? this.profile,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class HomeownerProfileCubit extends Cubit<HomeownerProfileState> {
  HomeownerProfileCubit(this._repository)
    : super(const HomeownerProfileState.initial());

  final HomeownerProfileRepository _repository;
  StreamSubscription<HomeownerProfileData?>? _subscription;

  void start() {
    _subscription?.cancel();
    emit(state.copyWith(loading: true, clearError: true));
    _subscription = _repository.watchCurrentProfile().listen(
      (profile) {
        emit(
          state.copyWith(
            loading: false,
            profile: profile,
            clearError: true,
          ),
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        emit(state.copyWith(loading: false, error: '$error'));
      },
    );
  }

  Future<void> logout() async {
    emit(state.copyWith(processing: true, clearError: true));
    try {
      await _repository.signOut();
      emit(state.copyWith(processing: false, clearError: true));
    } catch (error) {
      emit(state.copyWith(processing: false, error: '$error'));
    }
  }

  Future<void> deleteAccount() async {
    emit(state.copyWith(processing: true, clearError: true));
    try {
      await _repository.scheduleAccountDeletion();
      await _repository.signOut();
      emit(state.copyWith(processing: false, clearError: true));
    } catch (error) {
      emit(state.copyWith(processing: false, error: '$error'));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
