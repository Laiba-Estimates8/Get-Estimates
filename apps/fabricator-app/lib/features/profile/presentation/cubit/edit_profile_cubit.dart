import 'dart:async';

import 'package:app/features/profile/application/usecases/load_profile_usecase.dart';
import 'package:app/features/profile/application/usecases/remove_profile_photo_usecase.dart';
import 'package:app/features/profile/application/usecases/update_profile_usecase.dart';
import 'package:app/features/profile/application/usecases/update_profile_photo_usecase.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/entities/update_fabricator_profile_input.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum EditProfileSuccessAction { saveProfile, updatePhoto, removePhoto }

@immutable
class EditProfileState {
  const EditProfileState({
    required this.loading,
    required this.saving,
    required this.profile,
    required this.successAction,
    this.error,
  });

  const EditProfileState.initial()
    : loading = true,
      saving = false,
      profile = null,
      successAction = null,
      error = null;

  final bool loading;
  final bool saving;
  final FabricatorProfile? profile;
  final EditProfileSuccessAction? successAction;
  final String? error;

  EditProfileState copyWith({
    bool? loading,
    bool? saving,
    FabricatorProfile? profile,
    EditProfileSuccessAction? successAction,
    String? error,
    bool clearError = false,
    bool clearSuccessAction = false,
  }) {
    return EditProfileState(
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      profile: profile ?? this.profile,
      successAction: clearSuccessAction
          ? null
          : successAction ?? this.successAction,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class EditProfileCubit extends Cubit<EditProfileState> {
  EditProfileCubit(
    this._loadProfile,
    this._updateProfile,
    this._updateProfilePhoto,
    this._removeProfilePhoto,
  ) : super(const EditProfileState.initial());

  final LoadProfileUseCase _loadProfile;
  final UpdateProfileUseCase _updateProfile;
  final UpdateProfilePhotoUseCase _updateProfilePhoto;
  final RemoveProfilePhotoUseCase _removeProfilePhoto;

  Future<void> initialize() async {
    emit(
      state.copyWith(loading: true, clearError: true, clearSuccessAction: true),
    );
    final result = await _loadProfile();
    result.when(
      success: (profile) {
        emit(
          state.copyWith(
            loading: false,
            profile: profile,
            clearError: true,
            clearSuccessAction: true,
          ),
        );
      },
      failure: (failure) {
        emit(state.copyWith(loading: false, error: failure.message));
      },
    );
  }

  Future<void> save(UpdateFabricatorProfileInput input) async {
    if (isClosed || state.saving) return;
    emit(
      state.copyWith(saving: true, clearError: true, clearSuccessAction: true),
    );
    final result = await _updateProfile(input);
    if (isClosed) return;
    await result.when<Future<void>>(
      success: (_) async {
        await _refreshAfterSuccessfulAction(
          EditProfileSuccessAction.saveProfile,
        );
      },
      failure: (failure) async {
        emit(state.copyWith(saving: false, error: failure.message));
      },
    );
  }

  Future<void> updatePhoto(String localPath) async {
    emit(
      state.copyWith(saving: true, clearError: true, clearSuccessAction: true),
    );
    final result = await _updateProfilePhoto(localPath);
    result.when(
      success: (_) async {
        await _refreshAfterSuccessfulAction(
          EditProfileSuccessAction.updatePhoto,
        );
      },
      failure: (failure) {
        emit(state.copyWith(saving: false, error: failure.message));
      },
    );
  }

  Future<void> removePhoto() async {
    emit(
      state.copyWith(saving: true, clearError: true, clearSuccessAction: true),
    );
    final result = await _removeProfilePhoto();
    result.when(
      success: (_) async {
        await _refreshAfterSuccessfulAction(
          EditProfileSuccessAction.removePhoto,
        );
      },
      failure: (failure) {
        emit(state.copyWith(saving: false, error: failure.message));
      },
    );
  }

  Future<void> _refreshAfterSuccessfulAction(
    EditProfileSuccessAction action,
  ) async {
    final refreshed = await _loadProfile();
    if (isClosed) return;
    refreshed.when(
      success: (profile) {
        emit(
          state.copyWith(
            saving: false,
            profile: profile,
            successAction: action,
            clearError: true,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            saving: false,
            successAction: action,
            error: failure.message,
          ),
        );
      },
    );
  }

  void clearSuccessAction() {
    if (state.successAction == null) {
      return;
    }
    emit(state.copyWith(clearSuccessAction: true, clearError: true));
  }
}
