import 'dart:async';

import 'package:app/features/profile/application/usecases/load_profile_usecase.dart';
import 'package:app/features/profile/application/usecases/update_profile_usecase.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/entities/update_fabricator_profile_input.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@immutable
class EditProfileState {
  const EditProfileState({
    required this.loading,
    required this.saving,
    required this.profile,
    required this.saved,
    this.error,
  });

  const EditProfileState.initial()
    : loading = true,
      saving = false,
      profile = null,
      saved = false,
      error = null;

  final bool loading;
  final bool saving;
  final FabricatorProfile? profile;
  final bool saved;
  final String? error;

  EditProfileState copyWith({
    bool? loading,
    bool? saving,
    FabricatorProfile? profile,
    bool? saved,
    String? error,
    bool clearError = false,
  }) {
    return EditProfileState(
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      profile: profile ?? this.profile,
      saved: saved ?? this.saved,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class EditProfileCubit extends Cubit<EditProfileState> {
  EditProfileCubit(this._loadProfile, this._updateProfile)
    : super(const EditProfileState.initial());

  final LoadProfileUseCase _loadProfile;
  final UpdateProfileUseCase _updateProfile;

  Future<void> initialize() async {
    emit(state.copyWith(loading: true, saved: false, clearError: true));
    final result = await _loadProfile();
    result.when(
      success: (profile) {
        emit(
          state.copyWith(
            loading: false,
            profile: profile,
            saved: false,
            clearError: true,
          ),
        );
      },
      failure: (failure) {
        emit(state.copyWith(loading: false, error: failure.message));
      },
    );
  }

  Future<void> save(UpdateFabricatorProfileInput input) async {
    emit(state.copyWith(saving: true, saved: false, clearError: true));
    final result = await _updateProfile(input);
    result.when(
      success: (_) async {
        final refreshed = await _loadProfile();
        refreshed.when(
          success: (profile) {
            emit(
              state.copyWith(
                saving: false,
                profile: profile,
                saved: true,
                clearError: true,
              ),
            );
          },
          failure: (failure) {
            emit(
              state.copyWith(
                saving: false,
                saved: true,
                error: failure.message,
              ),
            );
          },
        );
      },
      failure: (failure) {
        emit(state.copyWith(saving: false, error: failure.message));
      },
    );
  }

  void clearSavedFlag() {
    if (!state.saved) {
      return;
    }
    emit(state.copyWith(saved: false, clearError: true));
  }
}
