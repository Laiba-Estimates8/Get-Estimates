import 'dart:async';

import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/support/otp_auth_error_messages.dart';
import 'package:app/features/auth/application/usecases/resend_phone_otp_usecase.dart';
import 'package:app/features/auth/application/usecases/submit_otp_verification_usecase.dart';
import 'package:app/features/auth/domain/entities/otp_auth_failure.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum OtpVerificationStatus {
  idle,
  submitting,
  resendInProgress,
  success,
  resendSuccess,
  failure,
  resendFailure,
}

@immutable
class OtpVerificationState {
  const OtpVerificationState({
    required this.status,
    required this.otpCode,
    required this.secondsRemaining,
    required this.channel,
    required this.cooldownSeconds,
    required this.phoneFallbackUnlocked,
    this.errorMessage,
    this.infoMessage,
    this.navigation,
    this.verificationId,
    this.sessionId,
    this.phoneNumber = '',
    this.flow = 'phone-signup',
    this.fullNameOverride = '',
    this.allowGuestProfileCompletion = false,
    this.failureReason,
  });

  const OtpVerificationState.initial()
    : this(
        status: OtpVerificationStatus.idle,
        otpCode: '',
        secondsRemaining: 60,
        channel: 'whatsapp',
        cooldownSeconds: 60,
        phoneFallbackUnlocked: false,
      );

  final OtpVerificationStatus status;
  final String otpCode;
  final int secondsRemaining;
  final String channel;
  final int cooldownSeconds;
  final bool phoneFallbackUnlocked;
  final String? errorMessage;
  final String? infoMessage;
  final AuthNavigationResult? navigation;
  final String? verificationId;
  final String? sessionId;
  final String phoneNumber;
  final String flow;
  final String fullNameOverride;
  final bool allowGuestProfileCompletion;
  final OtpAuthFailureReason? failureReason;

  bool get isLoading =>
      status == OtpVerificationStatus.submitting ||
      status == OtpVerificationStatus.resendInProgress;

  bool get canConfirm =>
      otpCode.length == 6 &&
      channel == 'whatsapp' &&
      sessionId?.isNotEmpty == true &&
      !isLoading;

  OtpVerificationState copyWith({
    OtpVerificationStatus? status,
    String? otpCode,
    int? secondsRemaining,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
    AuthNavigationResult? navigation,
    bool clearNavigation = false,
    String? verificationId,
    bool clearVerificationId = false,
    String? sessionId,
    bool clearSessionId = false,
    String? phoneNumber,
    String? flow,
    String? fullNameOverride,
    bool? allowGuestProfileCompletion,
    String? channel,
    int? cooldownSeconds,
    bool? phoneFallbackUnlocked,
    OtpAuthFailureReason? failureReason,
    bool clearFailureReason = false,
  }) {
    return OtpVerificationState(
      status: status ?? this.status,
      otpCode: otpCode ?? this.otpCode,
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
      channel: channel ?? this.channel,
      cooldownSeconds: cooldownSeconds ?? this.cooldownSeconds,
      phoneFallbackUnlocked:
          phoneFallbackUnlocked ?? this.phoneFallbackUnlocked,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      infoMessage: clearInfo ? null : infoMessage ?? this.infoMessage,
      navigation: clearNavigation ? null : navigation ?? this.navigation,
      verificationId: clearVerificationId
          ? null
          : verificationId ?? this.verificationId,
      sessionId: clearSessionId ? null : sessionId ?? this.sessionId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      flow: flow ?? this.flow,
      fullNameOverride: fullNameOverride ?? this.fullNameOverride,
      allowGuestProfileCompletion:
          allowGuestProfileCompletion ?? this.allowGuestProfileCompletion,
      failureReason: clearFailureReason
          ? null
          : failureReason ?? this.failureReason,
    );
  }
}

class OtpVerificationCubit extends Cubit<OtpVerificationState> {
  OtpVerificationCubit(
    this._loadDraft,
    this._submitOtpVerification,
    this._resendPhoneOtp,
  ) : super(const OtpVerificationState.initial());

  final LoadAuthSignUpDraftUseCase _loadDraft;
  final SubmitOtpVerificationUseCase _submitOtpVerification;
  final ResendPhoneOtpUseCase _resendPhoneOtp;
  Timer? _resendTimer;

  void initialize({
    String? verificationId,
    String? sessionId,
    String phoneNumber = '',
    String flow = 'phone-signup',
    String fullNameOverride = '',
    bool allowGuestProfileCompletion = false,
    String channel = 'whatsapp',
    int cooldownSeconds = 60,
    bool phoneFallbackUnlocked = false,
  }) {
    _resendTimer?.cancel();
    emit(
      state.copyWith(
        status: OtpVerificationStatus.idle,
        verificationId: verificationId,
        sessionId: sessionId,
        phoneNumber: phoneNumber,
        flow: flow,
        fullNameOverride: fullNameOverride,
        allowGuestProfileCompletion: allowGuestProfileCompletion,
        // Ignore stale route arguments from the removed Firebase Phone Auth
        // path. The verifier accepts WhatsApp sessions only.
        channel: 'whatsapp',
        cooldownSeconds: cooldownSeconds,
        phoneFallbackUnlocked: false,
        otpCode: '',
        secondsRemaining: cooldownSeconds,
        clearError: true,
        clearInfo: true,
        clearNavigation: true,
        clearFailureReason: true,
      ),
    );
    _startResendTimer(cooldownSeconds);
  }

  void updateOtpCode(String rawValue) {
    final digits = rawValue.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 6 ? digits.substring(0, 6) : digits;
    emit(
      state.copyWith(
        otpCode: limited,
        clearError: true,
        clearFailureReason: true,
        status: state.isLoading ? state.status : OtpVerificationStatus.idle,
      ),
    );
  }

  Future<void> verifyOtp() async {
    final sessionId = state.sessionId;
    if (state.channel != 'whatsapp' || sessionId?.isNotEmpty != true) {
      emit(
        state.copyWith(
          status: OtpVerificationStatus.failure,
          errorMessage:
              'Your WhatsApp verification session expired. Request a new code to continue.',
          failureReason: OtpAuthFailureReason.sessionExpired,
        ),
      );
      return;
    }
    if (state.otpCode.length != 6) return;
    emit(
      state.copyWith(
        status: OtpVerificationStatus.submitting,
        clearError: true,
        clearInfo: true,
        clearNavigation: true,
        clearFailureReason: true,
      ),
    );
    try {
      final result = await _submitOtpVerification(
        verificationId: state.verificationId ?? '',
        smsCode: state.otpCode,
        phoneNumber: state.phoneNumber,
        flow: state.flow,
        draft: _loadDraft(),
        channel: 'whatsapp',
        sessionId: sessionId,
        fullNameOverride: state.fullNameOverride,
        allowGuestProfileCompletion: state.allowGuestProfileCompletion,
      );
      result.when(
        success: (navigation) {
          emit(
            state.copyWith(
              status: OtpVerificationStatus.success,
              navigation: navigation,
              clearFailureReason: true,
            ),
          );
        },
        failure: (failure) {
          emit(
            state.copyWith(
              status: OtpVerificationStatus.failure,
              errorMessage: failure.message,
              failureReason: otpAuthFailureReasonFromFailure(failure),
              otpCode: '',
              clearNavigation: true,
            ),
          );
        },
      );
    } catch (error) {
      final reason = error is OtpAuthException ? error.reason : null;
      emit(
        state.copyWith(
          status: OtpVerificationStatus.failure,
          errorMessage: _friendlyAsyncError(error),
          failureReason: reason,
          otpCode: '',
          clearNavigation: true,
        ),
      );
    }
  }

  Future<void> resendOtp() async {
    if (state.phoneNumber.trim().isEmpty || state.isLoading) return;
    emit(
      state.copyWith(
        status: OtpVerificationStatus.resendInProgress,
        otpCode: '',
        clearError: true,
        clearInfo: true,
        clearNavigation: true,
        clearFailureReason: true,
      ),
    );
    try {
      final result = await _resendPhoneOtp(
        phoneNumber: state.phoneNumber,
        flow: state.flow,
        draft: _loadDraft(),
        currentChannel: 'whatsapp',
        fullNameOverride: state.fullNameOverride,
        allowGuestProfileCompletion: state.allowGuestProfileCompletion,
        phoneFallbackUnlocked: false,
      );
      result.when(
        success: (value) {
          final args = value.navigation.arguments ?? const <String, dynamic>{};
          final nextSessionId = args['sessionId'] as String? ?? state.sessionId;
          final nextCooldown =
              (args['cooldownSeconds'] as int?) ?? state.cooldownSeconds;
          emit(
            state.copyWith(
              status: OtpVerificationStatus.resendSuccess,
              infoMessage: value.message,
              verificationId: null,
              sessionId: nextSessionId,
              channel: 'whatsapp',
              cooldownSeconds: nextCooldown,
              phoneFallbackUnlocked: false,
              secondsRemaining: nextCooldown,
              clearFailureReason: true,
            ),
          );
          _startResendTimer(nextCooldown);
        },
        failure: (failure) {
          emit(
            state.copyWith(
              status: OtpVerificationStatus.resendFailure,
              errorMessage: failure.message,
              failureReason: otpAuthFailureReasonFromFailure(failure),
            ),
          );
        },
      );
    } catch (error) {
      final reason = error is OtpAuthException ? error.reason : null;
      emit(
        state.copyWith(
          status: OtpVerificationStatus.resendFailure,
          errorMessage: _friendlyAsyncError(error),
          failureReason: reason,
        ),
      );
    }
  }

  void clearTransientState() {
    emit(
      state.copyWith(
        status: OtpVerificationStatus.idle,
        clearError: true,
        clearInfo: true,
        clearNavigation: true,
        clearFailureReason: true,
      ),
    );
  }

  void abandonSession() {
    _resendTimer?.cancel();
    emit(
      state.copyWith(
        status: OtpVerificationStatus.idle,
        otpCode: '',
        secondsRemaining: 0,
        phoneNumber: '',
        cooldownSeconds: 60,
        clearVerificationId: true,
        clearSessionId: true,
        clearError: true,
        clearInfo: true,
        clearNavigation: true,
        clearFailureReason: true,
      ),
    );
  }

  void _startResendTimer([int? seconds]) {
    _resendTimer?.cancel();
    if (seconds != null && state.secondsRemaining != seconds) {
      emit(state.copyWith(secondsRemaining: seconds));
    }
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isClosed) {
        timer.cancel();
        return;
      }
      if (state.secondsRemaining <= 0) {
        timer.cancel();
        return;
      }
      emit(state.copyWith(secondsRemaining: state.secondsRemaining - 1));
    });
  }

  @override
  Future<void> close() {
    _resendTimer?.cancel();
    return super.close();
  }

  String _friendlyAsyncError(Object error) {
    if (error is OtpAuthException) {
      return otpAuthFailureMessage(error.reason);
    }
    return 'We could not complete WhatsApp verification. Please try again.';
  }
}
