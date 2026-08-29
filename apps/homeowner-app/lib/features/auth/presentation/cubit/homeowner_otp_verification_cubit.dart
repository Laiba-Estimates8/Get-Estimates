import 'dart:async';

import 'package:app/features/auth/application/models/homeowner_auth_navigation_target.dart';
import 'package:app/features/auth/application/models/homeowner_otp_result.dart';
import 'package:app/features/auth/application/support/homeowner_otp_error_messages.dart';
import 'package:app/features/auth/application/use_cases/resend_homeowner_otp_use_case.dart';
import 'package:app/features/auth/application/use_cases/submit_homeowner_otp_verification_use_case.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_auth_flow.dart';
import 'package:app/features/auth/domain/models/homeowner_otp_failure.dart';
import 'package:app/features/auth/domain/models/otp_auth_resolution.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum HomeownerOtpVerificationStatus {
  idle,
  submitting,
  resendInProgress,
  verified,
  resent,
  failure,
}

@immutable
class HomeownerOtpVerificationState {
  const HomeownerOtpVerificationState({
    required this.status,
    required this.secondsRemaining,
    required this.channel,
    required this.phoneFallbackUnlocked,
    this.message,
    this.errorMessage,
    this.failureReason,
    this.navigation,
    this.resolution,
  });

  const HomeownerOtpVerificationState.initial()
    : this(
        status: HomeownerOtpVerificationStatus.idle,
        secondsRemaining: 60,
        channel: 'phone',
        phoneFallbackUnlocked: false,
      );

  final HomeownerOtpVerificationStatus status;
  final int secondsRemaining;
  final String channel;
  final bool phoneFallbackUnlocked;
  final String? message;
  final String? errorMessage;
  final HomeownerOtpFailureReason? failureReason;
  final HomeownerAuthNavigationTarget? navigation;
  final OtpAuthResolution? resolution;

  bool get isLoading =>
      status == HomeownerOtpVerificationStatus.submitting ||
      status == HomeownerOtpVerificationStatus.resendInProgress;

  HomeownerOtpVerificationState copyWith({
    HomeownerOtpVerificationStatus? status,
    int? secondsRemaining,
    String? channel,
    bool? phoneFallbackUnlocked,
    String? message,
    bool clearMessage = false,
    String? errorMessage,
    bool clearError = false,
    HomeownerOtpFailureReason? failureReason,
    bool clearFailureReason = false,
    HomeownerAuthNavigationTarget? navigation,
    bool clearNavigation = false,
    OtpAuthResolution? resolution,
    bool clearResolution = false,
  }) {
    return HomeownerOtpVerificationState(
      status: status ?? this.status,
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
      channel: channel ?? this.channel,
      phoneFallbackUnlocked:
          phoneFallbackUnlocked ?? this.phoneFallbackUnlocked,
      message: clearMessage ? null : message ?? this.message,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      failureReason: clearFailureReason
          ? null
          : failureReason ?? this.failureReason,
      navigation: clearNavigation ? null : navigation ?? this.navigation,
      resolution: clearResolution ? null : resolution ?? this.resolution,
    );
  }
}

class HomeownerOtpVerificationCubit
    extends Cubit<HomeownerOtpVerificationState> {
  HomeownerOtpVerificationCubit(this._submitOtpVerification, this._resendOtp)
    : super(const HomeownerOtpVerificationState.initial());

  final SubmitHomeownerOtpVerificationUseCase _submitOtpVerification;
  final ResendHomeownerOtpUseCase _resendOtp;
  Timer? _timer;

  void initialize({
    required String channel,
    required int cooldownSeconds,
    required bool phoneFallbackUnlocked,
  }) {
    emit(
      state.copyWith(
        status: HomeownerOtpVerificationStatus.idle,
        channel: channel,
        phoneFallbackUnlocked: phoneFallbackUnlocked,
        secondsRemaining: cooldownSeconds,
        clearMessage: true,
        clearError: true,
        clearFailureReason: true,
        clearNavigation: true,
        clearResolution: true,
      ),
    );
    _startTimer(cooldownSeconds);
  }

  Future<void> verifyOtp({
    required String otp,
    required String channel,
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String fullName,
    required String city,
    required bool allowProfileCompletion,
    String? verificationId,
    String? sessionId,
  }) async {
    emit(
      state.copyWith(
        status: HomeownerOtpVerificationStatus.submitting,
        clearMessage: true,
        clearError: true,
        clearFailureReason: true,
        clearNavigation: true,
        clearResolution: true,
      ),
    );
    try {
      final result = await _submitOtpVerification(
        otp: otp,
        channel: channel,
        phoneNumber: phoneNumber,
        flow: flow,
        fullName: fullName,
        city: city,
        allowProfileCompletion: allowProfileCompletion,
        verificationId: verificationId,
        sessionId: sessionId,
      );
      emit(
        state.copyWith(
          status: HomeownerOtpVerificationStatus.verified,
          message: result.message,
          resolution: result.resolution,
        ),
      );
    } catch (error) {
      final failureReason = error is HomeownerOtpException
          ? error.reason
          : HomeownerOtpFailureReason.unknown;
      emit(
        state.copyWith(
          status: HomeownerOtpVerificationStatus.failure,
          errorMessage: homeownerOtpFailureMessage(failureReason),
          failureReason: failureReason,
          clearNavigation: true,
          clearResolution: true,
        ),
      );
    }
  }

  Future<void> resend({
    required String phoneNumber,
    required HomeownerOtpAuthFlow flow,
    required String fullName,
    required String city,
    required bool allowProfileCompletion,
    required bool phoneFallbackUnlocked,
    required String currentChannel,
  }) async {
    emit(
      state.copyWith(
        status: HomeownerOtpVerificationStatus.resendInProgress,
        clearMessage: true,
        clearError: true,
        clearFailureReason: true,
        clearNavigation: true,
        clearResolution: true,
      ),
    );
    try {
      final result = await _resendOtp(
        phoneNumber: phoneNumber,
        flow: flow,
        currentChannel: currentChannel,
        fullName: fullName,
        city: city,
        allowProfileCompletion: allowProfileCompletion,
        phoneFallbackUnlocked: phoneFallbackUnlocked,
      );
      _emitResendResult(result);
    } catch (error) {
      final failureReason = error is HomeownerOtpException
          ? error.reason
          : HomeownerOtpFailureReason.unknown;
      emit(
        state.copyWith(
          status: HomeownerOtpVerificationStatus.failure,
          errorMessage: homeownerOtpFailureMessage(failureReason),
          failureReason: failureReason,
          clearNavigation: true,
          clearResolution: true,
        ),
      );
    }
  }

  void clearTransientState() {
    emit(
      state.copyWith(
        status: HomeownerOtpVerificationStatus.idle,
        clearMessage: true,
        clearError: true,
        clearFailureReason: true,
        clearNavigation: true,
        clearResolution: true,
      ),
    );
  }

  void _emitResendResult(HomeownerOtpResult result) {
    final args = result.navigation?.arguments ?? const <String, Object?>{};
    final cooldown =
        (args['cooldownSeconds'] as int?) ?? state.secondsRemaining;
    final nextChannel = (args['channel'] as String?) ?? state.channel;
    final nextFallback =
        (args['phoneFallbackUnlocked'] as bool?) ?? state.phoneFallbackUnlocked;
    emit(
      state.copyWith(
        status: result.resolution != null
            ? HomeownerOtpVerificationStatus.verified
            : HomeownerOtpVerificationStatus.resent,
        message: result.message,
        navigation: result.navigation,
        resolution: result.resolution,
        clearFailureReason: true,
        secondsRemaining: cooldown,
        channel: nextChannel,
        phoneFallbackUnlocked: nextFallback,
      ),
    );
    _startTimer(cooldown);
  }

  void _startTimer(int seconds) {
    _timer?.cancel();
    emit(state.copyWith(secondsRemaining: seconds));
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isClosed || state.secondsRemaining <= 0) {
        timer.cancel();
        return;
      }
      emit(state.copyWith(secondsRemaining: state.secondsRemaining - 1));
    });
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
