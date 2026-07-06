import 'package:app/features/auth/application/models/homeowner_auth_navigation_target.dart';
import 'package:app/features/auth/application/models/homeowner_phone_entry_result.dart';
import 'package:app/features/auth/application/use_cases/restore_pending_homeowner_auth_use_case.dart';
import 'package:app/features/auth/application/use_cases/start_homeowner_phone_verification_use_case.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum HomeownerPhoneEntryStatus {
  idle,
  loading,
  codeSent,
  restoredPending,
  verified,
  failure,
}

@immutable
class HomeownerPhoneEntryState {
  const HomeownerPhoneEntryState({
    required this.status,
    this.message,
    this.navigation,
    this.resolution,
  });

  const HomeownerPhoneEntryState.initial()
    : this(status: HomeownerPhoneEntryStatus.idle);

  final HomeownerPhoneEntryStatus status;
  final String? message;
  final HomeownerAuthNavigationTarget? navigation;
  final OtpAuthResolution? resolution;

  bool get isLoading => status == HomeownerPhoneEntryStatus.loading;

  HomeownerPhoneEntryState copyWith({
    HomeownerPhoneEntryStatus? status,
    String? message,
    bool clearMessage = false,
    HomeownerAuthNavigationTarget? navigation,
    bool clearNavigation = false,
    OtpAuthResolution? resolution,
    bool clearResolution = false,
  }) {
    return HomeownerPhoneEntryState(
      status: status ?? this.status,
      message: clearMessage ? null : message ?? this.message,
      navigation: clearNavigation ? null : navigation ?? this.navigation,
      resolution: clearResolution ? null : resolution ?? this.resolution,
    );
  }
}

class HomeownerPhoneEntryCubit extends Cubit<HomeownerPhoneEntryState> {
  HomeownerPhoneEntryCubit(
    this._startPhoneVerification,
    this._restorePendingPhoneAuth,
  ) : super(const HomeownerPhoneEntryState.initial());

  final StartHomeownerPhoneVerificationUseCase _startPhoneVerification;
  final RestorePendingHomeownerAuthUseCase _restorePendingPhoneAuth;

  Future<void> sendOtp({
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String fullName,
    required String city,
    required bool allowProfileCompletion,
    String preferredChannel = 'whatsapp',
  }) async {
    emit(
      state.copyWith(
        status: HomeownerPhoneEntryStatus.loading,
        clearMessage: true,
        clearNavigation: true,
        clearResolution: true,
      ),
    );

    try {
      final result = await _startPhoneVerification(
        phoneNumber: phoneNumber,
        flow: flow,
        fullName: fullName,
        city: city,
        allowProfileCompletion: allowProfileCompletion,
        preferredChannel: preferredChannel,
      );
      _emitResult(result);
    } catch (error) {
      emit(
        state.copyWith(
          status: HomeownerPhoneEntryStatus.failure,
          message: _friendlyMessage(error),
          clearNavigation: true,
          clearResolution: true,
        ),
      );
    }
  }

  Future<void> restorePending() async {
    emit(
      state.copyWith(
        status: HomeownerPhoneEntryStatus.loading,
        clearMessage: true,
        clearNavigation: true,
        clearResolution: true,
      ),
    );
    final result = await _restorePendingPhoneAuth();
    if (result.navigation == null) {
      emit(
        state.copyWith(
          status: HomeownerPhoneEntryStatus.failure,
          message: result.message,
          clearNavigation: true,
          clearResolution: true,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        status: HomeownerPhoneEntryStatus.restoredPending,
        message: result.message,
        navigation: result.navigation,
      ),
    );
  }

  void clearTransientState() {
    emit(
      state.copyWith(
        status: HomeownerPhoneEntryStatus.idle,
        clearMessage: true,
        clearNavigation: true,
        clearResolution: true,
      ),
    );
  }

  void _emitResult(HomeownerPhoneEntryResult result) {
    final status = result.resolution != null
        ? HomeownerPhoneEntryStatus.verified
        : result.navigation != null
        ? HomeownerPhoneEntryStatus.codeSent
        : HomeownerPhoneEntryStatus.failure;
    emit(
      state.copyWith(
        status: status,
        message: result.message,
        navigation: result.navigation,
        resolution: result.resolution,
      ),
    );
  }

  String _friendlyMessage(Object error) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    return raw.isNotEmpty ? raw : 'We could not send the OTP right now.';
  }
}
