import 'dart:async';

import 'package:app/core/logging/fabricator_logger.dart';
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

  Future<void> _cancelProfileWatch(String operation) async {
    final subscription = _subscription;
    if (subscription == null) {
      return;
    }
    _subscription = null;
    final traceId = FabricatorLogger.traceId('profile-cubit');
    FabricatorLogger.info('profile_cubit_step', <String, Object?>{
      'traceId': traceId,
      'feature': 'profile',
      'route': 'profile',
      'operation': operation,
      'step': 'cancel_profile_watch_start',
    });
    try {
      await subscription.cancel().timeout(const Duration(seconds: 2));
      FabricatorLogger.info('profile_cubit_step', <String, Object?>{
        'traceId': traceId,
        'feature': 'profile',
        'route': 'profile',
        'operation': operation,
        'step': 'cancel_profile_watch_done',
      });
    } on TimeoutException {
      FabricatorLogger.warning('profile_cubit_step', <String, Object?>{
        'traceId': traceId,
        'feature': 'profile',
        'route': 'profile',
        'operation': operation,
        'step': 'cancel_profile_watch_timeout',
      });
    } catch (error, stackTrace) {
      FabricatorLogger.error(
        'profile_cubit_step',
        <String, Object?>{
          'traceId': traceId,
          'feature': 'profile',
          'route': 'profile',
          'operation': operation,
          'step': 'cancel_profile_watch_error',
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> initialize({String? userId}) async {
    await _cancelProfileWatch('initialize');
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
    final traceId = FabricatorLogger.traceId('profile-cubit');
    FabricatorLogger.info('profile_cubit_step', <String, Object?>{
      'traceId': traceId,
      'feature': 'profile',
      'route': 'profile',
      'operation': 'signOut',
      'step': 'sign_out_start',
    });
    await _cancelProfileWatch('signOut');
    emit(state.copyWith(processing: true, clearError: true));
    FabricatorLogger.info('profile_cubit_step', <String, Object?>{
      'traceId': traceId,
      'feature': 'profile',
      'route': 'profile',
      'operation': 'signOut',
      'step': 'sign_out_usecase_start',
    });
    final result = await _signOut();
    result.when(
      success: (_) {
        FabricatorLogger.info('profile_cubit_step', <String, Object?>{
          'traceId': traceId,
          'feature': 'profile',
          'route': 'profile',
          'operation': 'signOut',
          'step': 'sign_out_success',
        });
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
        FabricatorLogger.warning('profile_cubit_step', <String, Object?>{
          'traceId': traceId,
          'feature': 'profile',
          'route': 'profile',
          'operation': 'signOut',
          'step': 'sign_out_failure',
          'message': failure.message,
        });
        emit(state.copyWith(processing: false, error: failure.message));
      },
    );
  }

  Future<void> requestAccountDeletion() async {
    _isSigningOut = true;
    final traceId = FabricatorLogger.traceId('profile-cubit');
    FabricatorLogger.info('profile_cubit_step', <String, Object?>{
      'traceId': traceId,
      'feature': 'profile',
      'route': 'profile',
      'operation': 'requestAccountDeletion',
      'step': 'delete_account_start',
    });
    await _cancelProfileWatch('requestAccountDeletion');
    emit(state.copyWith(processing: true, clearError: true));
    FabricatorLogger.info('profile_cubit_step', <String, Object?>{
      'traceId': traceId,
      'feature': 'profile',
      'route': 'profile',
      'operation': 'requestAccountDeletion',
      'step': 'delete_account_usecase_start',
    });
    final result = await _requestAccountDeletion();
    result.when(
      success: (_) {
        FabricatorLogger.info('profile_cubit_step', <String, Object?>{
          'traceId': traceId,
          'feature': 'profile',
          'route': 'profile',
          'operation': 'requestAccountDeletion',
          'step': 'delete_account_success',
        });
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
        FabricatorLogger.warning('profile_cubit_step', <String, Object?>{
          'traceId': traceId,
          'feature': 'profile',
          'route': 'profile',
          'operation': 'requestAccountDeletion',
          'step': 'delete_account_failure',
          'message': failure.message,
        });
        emit(state.copyWith(processing: false, error: failure.message));
      },
    );
  }

  void clearAction() {
    emit(state.copyWith(action: ProfileAction.none, clearError: true));
  }

  @override
  Future<void> close() async {
    await _cancelProfileWatch('close');
    return super.close();
  }
}
