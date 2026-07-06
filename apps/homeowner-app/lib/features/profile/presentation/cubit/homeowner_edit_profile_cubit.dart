import 'package:app/features/profile/data/repositories/homeowner_profile_repository.dart';
import 'package:app/features/profile/domain/entities/homeowner_profile_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class HomeownerEditProfileState {
  const HomeownerEditProfileState({
    required this.loading,
    required this.saving,
    this.profile,
    this.error,
    this.saved = false,
  });

  const HomeownerEditProfileState.initial()
    : loading = true,
      saving = false,
      profile = null,
      error = null,
      saved = false;

  final bool loading;
  final bool saving;
  final HomeownerProfileData? profile;
  final String? error;
  final bool saved;

  HomeownerEditProfileState copyWith({
    bool? loading,
    bool? saving,
    HomeownerProfileData? profile,
    String? error,
    bool? saved,
    bool clearError = false,
  }) {
    return HomeownerEditProfileState(
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      profile: profile ?? this.profile,
      error: clearError ? null : error ?? this.error,
      saved: saved ?? this.saved,
    );
  }
}

class HomeownerEditProfileCubit extends Cubit<HomeownerEditProfileState> {
  HomeownerEditProfileCubit(this._repository)
    : super(const HomeownerEditProfileState.initial());

  final HomeownerProfileRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true, saved: false));
    try {
      final profile = await _repository.fetchCurrentProfile();
      emit(
        state.copyWith(
          loading: false,
          profile: profile,
          clearError: true,
          saved: false,
        ),
      );
    } catch (error) {
      emit(state.copyWith(loading: false, error: '$error', saved: false));
    }
  }

  Future<void> save(String name) async {
    if (name.trim().isEmpty) {
      emit(state.copyWith(error: 'Please enter your full name.', saved: false));
      return;
    }
    emit(state.copyWith(saving: true, clearError: true, saved: false));
    try {
      await _repository.updateProfileName(name.trim());
      emit(state.copyWith(saving: false, saved: true, clearError: true));
    } catch (error) {
      emit(state.copyWith(saving: false, error: '$error', saved: false));
    }
  }
}
