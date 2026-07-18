import 'dart:async';

import 'package:app/core/logging/homeowner_logger.dart';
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

  final HomeownerProfileRepositoryContract _repository;
  StreamSubscription<HomeownerProfileData?>? _subscription;

  void start() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    HomeownerLogger.info('cubit_watch_start', <String, Object?>{
      'owner': runtimeType.toString(),
      'feature': 'profile',
      'route': 'profile',
      'traceId': HomeownerLogger.activeTraceId,
      'operation': 'watchCurrentProfile',
    });
    emit(state.copyWith(loading: true, clearError: true));
    _subscription = _repository.watchCurrentProfile().listen(
      (profile) {
        HomeownerLogger.info('cubit_watch_result', <String, Object?>{
          'owner': runtimeType.toString(),
          'feature': 'profile',
          'route': 'profile',
          'traceId': HomeownerLogger.activeTraceId,
          'operation': 'watchCurrentProfile',
          'hasProfile': profile != null,
        });
        emit(
          state.copyWith(loading: false, profile: profile, clearError: true),
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        HomeownerLogger.error(
          'cubit_watch_error',
          <String, Object?>{
            'owner': runtimeType.toString(),
            'feature': 'profile',
            'route': 'profile',
            'traceId': HomeownerLogger.activeTraceId,
            'operation': 'watchCurrentProfile',
            'errorType': error.runtimeType.toString(),
          },
          error: error,
          stackTrace: stackTrace,
        );
        emit(state.copyWith(loading: false, error: '$error'));
      },
    );
  }

  Future<void> logout() async {
    HomeownerLogger.info('profile_logout_start', <String, Object?>{
      'owner': runtimeType.toString(),
      'feature': 'profile',
      'route': 'profile',
      'traceId': HomeownerLogger.activeTraceId,
    });
    await _subscription?.cancel();
    _subscription = null;
    emit(state.copyWith(processing: true, clearError: true));
    try {
      await _repository.signOut();
      HomeownerLogger.info('profile_logout_success', <String, Object?>{
        'owner': runtimeType.toString(),
        'feature': 'profile',
        'route': 'profile',
        'traceId': HomeownerLogger.activeTraceId,
      });
      emit(
        state.copyWith(
          loading: false,
          processing: false,
          profile: null,
          clearError: true,
        ),
      );
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'profile_logout_error',
        <String, Object?>{
          'owner': runtimeType.toString(),
          'feature': 'profile',
          'route': 'profile',
          'traceId': HomeownerLogger.activeTraceId,
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(processing: false, error: '$error'));
    }
  }

  Future<void> deleteAccount() async {
    HomeownerLogger.info('profile_delete_account_start', <String, Object?>{
      'owner': runtimeType.toString(),
      'feature': 'profile',
      'route': 'profile',
      'traceId': HomeownerLogger.activeTraceId,
    });
    await _subscription?.cancel();
    _subscription = null;
    emit(state.copyWith(processing: true, clearError: true));
    try {
      await _repository.scheduleAccountDeletion();
      await _repository.signOut();
      HomeownerLogger.info('profile_delete_account_success', <String, Object?>{
        'owner': runtimeType.toString(),
        'feature': 'profile',
        'route': 'profile',
        'traceId': HomeownerLogger.activeTraceId,
      });
      emit(
        state.copyWith(
          loading: false,
          processing: false,
          profile: null,
          clearError: true,
        ),
      );
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'profile_delete_account_error',
        <String, Object?>{
          'owner': runtimeType.toString(),
          'feature': 'profile',
          'route': 'profile',
          'traceId': HomeownerLogger.activeTraceId,
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(processing: false, error: '$error'));
    }
  }

  Future<void> updateProfileImage(String? localPath) async {
    final current = state.profile;
    if (current == null) return;
    HomeownerLogger.info('profile_image_update_start', <String, Object?>{
      'owner': runtimeType.toString(),
      'feature': 'profile',
      'route': 'profile',
      'traceId': HomeownerLogger.activeTraceId,
      'isDelete': localPath == 'DELETE',
    });
    emit(state.copyWith(processing: true, clearError: true));
    try {
      await _repository.updateProfile(
        name: current.name,
        city: current.city,
        newProfileImageLocalPath: localPath,
      );
      HomeownerLogger.info('profile_image_update_success', <String, Object?>{
        'owner': runtimeType.toString(),
        'feature': 'profile',
        'route': 'profile',
        'traceId': HomeownerLogger.activeTraceId,
      });
      emit(state.copyWith(processing: false, clearError: true));
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'profile_image_update_error',
        <String, Object?>{
          'owner': runtimeType.toString(),
          'feature': 'profile',
          'route': 'profile',
          'traceId': HomeownerLogger.activeTraceId,
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(processing: false, error: '$error'));
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
