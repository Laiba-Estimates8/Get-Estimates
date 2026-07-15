import 'package:app/core/logging/homeowner_logger.dart';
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

  final HomeownerProfileRepositoryContract _repository;

  Future<void> load() async {
    HomeownerLogger.info('cubit_watch_start', <String, Object?>{
      'owner': runtimeType.toString(),
      'feature': 'profile',
      'route': 'profile_edit',
      'traceId': HomeownerLogger.activeTraceId,
      'operation': 'fetchCurrentProfile',
    });
    emit(state.copyWith(loading: true, clearError: true, saved: false));
    try {
      final profile = await _repository.fetchCurrentProfile();
      HomeownerLogger.info('cubit_watch_result', <String, Object?>{
        'owner': runtimeType.toString(),
        'feature': 'profile',
        'route': 'profile_edit',
        'traceId': HomeownerLogger.activeTraceId,
        'operation': 'fetchCurrentProfile',
        'hasProfile': profile != null,
      });
      emit(
        state.copyWith(
          loading: false,
          profile: profile,
          clearError: true,
          saved: false,
        ),
      );
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'cubit_watch_error',
        <String, Object?>{
          'owner': runtimeType.toString(),
          'feature': 'profile',
          'route': 'profile_edit',
          'traceId': HomeownerLogger.activeTraceId,
          'operation': 'fetchCurrentProfile',
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(loading: false, error: '$error', saved: false));
    }
  }

  Future<void> save(
    String name,
    String city, {
    String? pendingProfileImagePath,
  }) async {
    if (name.trim().isEmpty) {
      HomeownerLogger.warning(
        'profile_edit_validation_failed',
        <String, Object?>{
          'owner': runtimeType.toString(),
          'feature': 'profile',
          'route': 'profile_edit',
          'traceId': HomeownerLogger.activeTraceId,
          'field': 'full_name',
        },
      );
      emit(state.copyWith(error: 'Please enter your full name.', saved: false));
      return;
    }
    HomeownerLogger.info('profile_edit_save_start', <String, Object?>{
      'owner': runtimeType.toString(),
      'feature': 'profile',
      'route': 'profile_edit',
      'traceId': HomeownerLogger.activeTraceId,
    });
    emit(state.copyWith(saving: true, clearError: true, saved: false));
    try {
      await _repository.updateProfile(
        name: name.trim(),
        city: city.trim(),
        newProfileImageLocalPath: pendingProfileImagePath,
      );
      HomeownerLogger.info('profile_edit_save_success', <String, Object?>{
        'owner': runtimeType.toString(),
        'feature': 'profile',
        'route': 'profile_edit',
        'traceId': HomeownerLogger.activeTraceId,
      });
      emit(state.copyWith(saving: false, saved: true, clearError: true));
    } catch (error, stackTrace) {
      HomeownerLogger.error(
        'profile_edit_save_error',
        <String, Object?>{
          'owner': runtimeType.toString(),
          'feature': 'profile',
          'route': 'profile_edit',
          'traceId': HomeownerLogger.activeTraceId,
          'errorType': error.runtimeType.toString(),
        },
        error: error,
        stackTrace: stackTrace,
      );
      emit(state.copyWith(saving: false, error: '$error', saved: false));
    }
  }
}
