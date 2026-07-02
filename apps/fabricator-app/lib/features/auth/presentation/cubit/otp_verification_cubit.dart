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
    this.errorMessage,
    this.infoMessage,
    this.navigation,
    this.verificationId,
  });

  const OtpVerificationState.initial()
    : this(status: OtpVerificationStatus.idle);

  final OtpVerificationStatus status;
  final String? errorMessage;
  final String? infoMessage;
  final AuthNavigationResult? navigation;
  final String? verificationId;

  OtpVerificationState copyWith({
    OtpVerificationStatus? status,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
    AuthNavigationResult? navigation,
    bool clearNavigation = false,
    String? verificationId,
  }) {
    return OtpVerificationState(
      status: status ?? this.status,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      infoMessage: clearInfo ? null : infoMessage ?? this.infoMessage,
      navigation: clearNavigation ? null : navigation ?? this.navigation,
      verificationId: verificationId ?? this.verificationId,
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

  void initialize({String? verificationId}) {
    emit(
      state.copyWith(
        status: OtpVerificationStatus.idle,
        verificationId: verificationId,
        clearError: true,
        clearInfo: true,
        clearNavigation: true,
      ),
    );
  }

  Future<void> verifyOtp({
    required String verificationId,
    required String smsCode,
    required String phoneNumber,
    required String fullNameOverride,
  }) async {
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
      smsCode: smsCode,
      phoneNumber: phoneNumber,
      draft: _loadDraft(),
      fullNameOverride: fullNameOverride,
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
            clearNavigation: true,
          ),
        );
      },
    );
  }

  Future<void> resendOtp({
    required String phoneNumber,
    required String flow,
    required String fullNameOverride,
  }) async {
    emit(
      state.copyWith(
        status: OtpVerificationStatus.resendInProgress,
        clearError: true,
        clearInfo: true,
        clearNavigation: true,
      ),
    );
    final result = await _resendPhoneOtp(
      phoneNumber: phoneNumber,
      flow: flow,
      draft: _loadDraft(),
      fullNameOverride: fullNameOverride,
    );
    result.when(
      success: (value) {
        emit(
          state.copyWith(
            status: OtpVerificationStatus.resendSuccess,
            infoMessage: value.message,
            verificationId:
                value.navigation.arguments?['verificationId'] as String? ??
                state.verificationId,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            status: OtpVerificationStatus.resendFailure,
            infoMessage: failure.message,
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
}
