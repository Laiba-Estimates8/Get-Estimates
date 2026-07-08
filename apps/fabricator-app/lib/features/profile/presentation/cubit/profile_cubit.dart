import 'dart:async';

import 'package:app/core/result/result.dart';
import 'package:app/features/profile/application/usecases/request_account_deletion_usecase.dart';
import 'package:app/features/profile/application/usecases/sign_out_usecase.dart';
import 'package:app/features/profile/application/usecases/watch_profile_usecase.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum ProfileAction { none, signedOut }

@immutable
class ProfileState {
  const ProfileState({
    required this.loading,
    required this.processing,
    required this.profile,
    required this.action,
    this.error,
  });

  const ProfileState.initial()
    : loading = true,
      processing = false,
      profile = null,
      action = ProfileAction.none,
      error = null;

  final bool loading;
  final bool processing;
  final FabricatorProfile? profile;
  final ProfileAction action;
  final String? error;

  ProfileState copyWith({
    bool? loading,
    bool? processing,
    FabricatorProfile? profile,
    ProfileAction? action,
    String? error,
    bool clearError = false,
  }) {
    return ProfileState(
      loading: loading ?? this.loading,
      processing: processing ?? this.processing,
      profile: profile ?? this.profile,
      action: action ?? this.action,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(
    this._watchProfile,
    this._signOut,
    this._requestAccountDeletion,
  ) : super(const ProfileState.initial());

  final WatchProfileUseCase _watchProfile;
  final SignOutUseCase _signOut;
  final RequestAccountDeletionUseCase _requestAccountDeletion;

  StreamSubscription<Result<FabricatorProfile>>? _subscription;
  bool _isSigningOut = false;

  Future<void> initialize({String? userId}) async {
    await _subscription?.cancel();
    emit(
      state.copyWith(
        loading: true,
        action: ProfileAction.none,
        clearError: true,
      ),
    );
    _subscription = _watchProfile(userId: userId).listen((result) {
      result.when(
        success: (profile) {
          if (_isSigningOut) {
            return;
          }
          emit(
            state.copyWith(
              loading: false,
              profile: profile,
              clearError: true,
            ),
          );
        },
        failure: (failure) {
          if (_isSigningOut) {
            return;
          }
          emit(state.copyWith(loading: false, error: failure.message));
        },
      );
    });
  }

  Future<void> signOut() async {
    _isSigningOut = true;
    await _subscription?.cancel();
    _subscription = null;
    emit(state.copyWith(processing: true, clearError: true));
    final result = await _signOut();
    result.when(
      success: (_) {
        emit(
          state.copyWith(
            processing: false,
            action: ProfileAction.signedOut,
            clearError: true,
          ),
        );
      },
      failure: (failure) {
        _isSigningOut = false;
        emit(state.copyWith(processing: false, error: failure.message));
      },
    );
  }

  Future<void> requestAccountDeletion() async {
    _isSigningOut = true;
    await _subscription?.cancel();
    _subscription = null;
    emit(state.copyWith(processing: true, clearError: true));
    final result = await _requestAccountDeletion();
    result.when(
      success: (_) {
        emit(
          state.copyWith(
            processing: false,
            action: ProfileAction.signedOut,
            clearError: true,
          ),
        );
      },
      failure: (failure) {
        _isSigningOut = false;
        emit(state.copyWith(processing: false, error: failure.message));
      },
    );
  }

  void clearAction() {
    emit(state.copyWith(action: ProfileAction.none, clearError: true));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
