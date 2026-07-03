import 'dart:async';

import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/usecases/resend_phone_otp_usecase.dart';
import 'package:app/features/auth/application/usecases/submit_otp_verification_usecase.dart';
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
    this.errorMessage,
    this.infoMessage,
    this.navigation,
    this.verificationId,
    this.phoneNumber = '',
    this.flow = 'phone-signup',
    this.fullNameOverride = '',
    this.allowGuestProfileCompletion = false,
  });

  const OtpVerificationState.initial()
    : this(
        status: OtpVerificationStatus.idle,
        otpCode: '',
        secondsRemaining: 60,
      );

  final OtpVerificationStatus status;
  final String otpCode;
  final int secondsRemaining;
  final String? errorMessage;
  final String? infoMessage;
  final AuthNavigationResult? navigation;
  final String? verificationId;
  final String phoneNumber;
  final String flow;
  final String fullNameOverride;
  final bool allowGuestProfileCompletion;

  bool get isLoading =>
      status == OtpVerificationStatus.submitting ||
      status == OtpVerificationStatus.resendInProgress;

  bool get canConfirm =>
      otpCode.length == 6 &&
      verificationId != null &&
      verificationId!.isNotEmpty &&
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
    String? phoneNumber,
    String? flow,
    String? fullNameOverride,
    bool? allowGuestProfileCompletion,
  }) {
    return OtpVerificationState(
      status: status ?? this.status,
      otpCode: otpCode ?? this.otpCode,
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      infoMessage: clearInfo ? null : infoMessage ?? this.infoMessage,
      navigation: clearNavigation ? null : navigation ?? this.navigation,
      verificationId: verificationId ?? this.verificationId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      flow: flow ?? this.flow,
      fullNameOverride: fullNameOverride ?? this.fullNameOverride,
      allowGuestProfileCompletion:
          allowGuestProfileCompletion ?? this.allowGuestProfileCompletion,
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
    String phoneNumber = '',
    String flow = 'phone-signup',
    String fullNameOverride = '',
    bool allowGuestProfileCompletion = false,
  }) {
    _resendTimer?.cancel();
    emit(
      state.copyWith(
        status: OtpVerificationStatus.idle,
        verificationId: verificationId,
        phoneNumber: phoneNumber,
        flow: flow,
        fullNameOverride: fullNameOverride,
        allowGuestProfileCompletion: allowGuestProfileCompletion,
        otpCode: '',
        secondsRemaining: 60,
        clearError: true,
        clearInfo: true,
        clearNavigation: true,
      ),
    );
    _startResendTimer();
  }

  void updateOtpCode(String rawValue) {
    final digits = rawValue.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 6 ? digits.substring(0, 6) : digits;
    emit(
      state.copyWith(
        otpCode: limited,
        clearError: true,
        status: state.isLoading ? state.status : OtpVerificationStatus.idle,
      ),
    );
  }

  Future<void> verifyOtp() async {
    final verificationId = state.verificationId;
    if (verificationId == null || verificationId.isEmpty) {
      emit(
        state.copyWith(
          status: OtpVerificationStatus.failure,
          errorMessage: 'Session expired. Please go back and resend.',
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
      ),
    );
    final result = await _submitOtpVerification(
      verificationId: verificationId,
      smsCode: state.otpCode,
      phoneNumber: state.phoneNumber,
      draft: _loadDraft(),
      fullNameOverride: state.fullNameOverride,
      allowGuestProfileCompletion: state.allowGuestProfileCompletion,
    );
    result.when(
      success: (navigation) {
        emit(
          state.copyWith(
            status: OtpVerificationStatus.success,
            navigation: navigation,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            status: OtpVerificationStatus.failure,
            errorMessage: failure.message,
            otpCode: '',
            clearNavigation: true,
          ),
        );
      },
    );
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
      ),
    );
    final result = await _resendPhoneOtp(
      phoneNumber: state.phoneNumber,
      flow: state.flow,
      draft: _loadDraft(),
      fullNameOverride: state.fullNameOverride,
      allowGuestProfileCompletion: state.allowGuestProfileCompletion,
    );
    result.when(
      success: (value) {
        final nextVerificationId =
            value.navigation.arguments?['verificationId'] as String? ??
            state.verificationId;
        emit(
          state.copyWith(
            status: OtpVerificationStatus.resendSuccess,
            infoMessage: value.message,
            verificationId: nextVerificationId,
          ),
        );
        _startResendTimer();
      },
      failure: (failure) {
        emit(
          state.copyWith(
            status: OtpVerificationStatus.resendFailure,
            errorMessage: failure.message,
          ),
        );
      },
    );
  }

  void clearTransientState() {
    emit(
      state.copyWith(
        status: OtpVerificationStatus.idle,
        clearError: true,
        clearInfo: true,
        clearNavigation: true,
      ),
    );
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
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
}
