import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/support/otp_auth_error_messages.dart';
import 'package:app/features/auth/application/usecases/restore_pending_phone_auth_usecase.dart';
import 'package:app/features/auth/application/usecases/start_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/entities/otp_auth_failure.dart';
import 'package:app/features/auth/domain/usecases/clear_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum PhoneEntryStatus {
  idle,
  requestingOtp,
  codeSent,
  verified,
  restoringPending,
  restoredPending,
  failure,
}

@immutable
class PhoneEntryState {
  const PhoneEntryState({
    required this.status,
    required this.fullName,
    required this.flowKind,
    required this.phoneDigits,
    required this.agreed,
    required this.allowGuestProfileCompletion,
    required this.requestedChannel,
    this.message,
    this.navigation,
    this.failureReason,
  });

  const PhoneEntryState.initial()
    : this(
        status: PhoneEntryStatus.idle,
        fullName: '',
        flowKind: 'phone-signup',
        phoneDigits: '',
        agreed: false,
        allowGuestProfileCompletion: false,
        requestedChannel: null,
      );

  final PhoneEntryStatus status;
  final String fullName;
  final String flowKind;
  final String phoneDigits;
  final bool agreed;
  final bool allowGuestProfileCompletion;
  final String? requestedChannel;
  final String? message;
  final AuthNavigationResult? navigation;
  final OtpAuthFailureReason? failureReason;

  bool get isBusy =>
      status == PhoneEntryStatus.requestingOtp ||
      status == PhoneEntryStatus.restoringPending;

  bool get canSend => phoneDigits.length == 10 && agreed && !isBusy;

  PhoneEntryState copyWith({
    PhoneEntryStatus? status,
    String? fullName,
    String? flowKind,
    String? phoneDigits,
    bool? agreed,
    bool? allowGuestProfileCompletion,
    String? requestedChannel,
    bool clearRequestedChannel = false,
    String? message,
    bool clearMessage = false,
    AuthNavigationResult? navigation,
    bool clearNavigation = false,
    OtpAuthFailureReason? failureReason,
    bool clearFailureReason = false,
  }) {
    return PhoneEntryState(
      status: status ?? this.status,
      fullName: fullName ?? this.fullName,
      flowKind: flowKind ?? this.flowKind,
      phoneDigits: phoneDigits ?? this.phoneDigits,
      agreed: agreed ?? this.agreed,
      allowGuestProfileCompletion:
          allowGuestProfileCompletion ?? this.allowGuestProfileCompletion,
      requestedChannel: clearRequestedChannel
          ? null
          : requestedChannel ?? this.requestedChannel,
      message: clearMessage ? null : message ?? this.message,
      navigation: clearNavigation ? null : navigation ?? this.navigation,
      failureReason: clearFailureReason
          ? null
          : failureReason ?? this.failureReason,
    );
  }
}

class PhoneEntryCubit extends Cubit<PhoneEntryState> {
  PhoneEntryCubit(
    this._loadDraft,
    this._startPhoneVerification,
    this._restorePendingPhoneAuth,
    this._clearPendingPhoneVerification,
  ) : super(const PhoneEntryState.initial());

  final LoadAuthSignUpDraftUseCase _loadDraft;
  final StartPhoneVerificationUseCase _startPhoneVerification;
  final RestorePendingPhoneAuthUseCase _restorePendingPhoneAuth;
  final ClearPendingPhoneVerificationUseCase _clearPendingPhoneVerification;

  void initialize({
    String flowKind = 'phone-signup',
    bool restoredPendingPhoneAuth = false,
    String initialPhoneNumber = '',
    bool allowGuestProfileCompletion = false,
  }) {
    final draft = _loadDraft();
    final normalizedDigits = _normalizePhoneDigits(initialPhoneNumber);
    emit(
      state.copyWith(
        fullName: draft.fullName.trim(),
        flowKind: flowKind,
        phoneDigits: normalizedDigits,
        agreed: normalizedDigits.isNotEmpty || state.agreed,
        allowGuestProfileCompletion: allowGuestProfileCompletion,
        status: PhoneEntryStatus.idle,
        clearRequestedChannel: true,
        clearMessage: true,
        clearNavigation: true,
        clearFailureReason: true,
      ),
    );
    if (restoredPendingPhoneAuth) {
      restorePendingPhoneAuth();
    }
  }

  void updatePhoneInput(String rawValue) {
    emit(state.copyWith(phoneDigits: _normalizePhoneDigits(rawValue)));
  }

  void setAgreed(bool agreed) {
    emit(state.copyWith(agreed: agreed));
  }

  Future<void> editPhoneNumber() async {
    try {
      await _clearPendingPhoneVerification();
    } catch (_) {
      // Active state must still be invalidated when local cleanup fails.
    }
    if (isClosed) return;
    emit(
      state.copyWith(
        status: PhoneEntryStatus.idle,
        clearRequestedChannel: true,
        clearMessage: true,
        clearNavigation: true,
        clearFailureReason: true,
      ),
    );
  }

  Future<void> sendOtp() async {
    if (!state.canSend) return;
    final draft = _loadDraft();
    final phoneNumber = '+92${state.phoneDigits}';
    emit(
      state.copyWith(
        status: PhoneEntryStatus.requestingOtp,
        requestedChannel: 'whatsapp',
        clearMessage: true,
        clearNavigation: true,
        clearFailureReason: true,
      ),
    );
    try {
      final result = await _startPhoneVerification(
        phoneNumber: phoneNumber,
        flow: state.flowKind,
        draft: draft,
        allowGuestProfileCompletion: state.allowGuestProfileCompletion,
      );
      result.when(
        success: (value) {
          final status = value.navigation.routeName.isEmpty
              ? PhoneEntryStatus.verified
              : value.navigation.routeName.contains('otp-verification')
              ? PhoneEntryStatus.codeSent
              : PhoneEntryStatus.verified;
          emit(
            state.copyWith(
              status: status,
              message: value.message,
              navigation: value.navigation,
              clearFailureReason: true,
            ),
          );
        },
        failure: (failure) {
          emit(
            state.copyWith(
              status: PhoneEntryStatus.failure,
              clearRequestedChannel: true,
              message: failure.message,
              failureReason: otpAuthFailureReasonFromFailure(failure),
              clearNavigation: true,
            ),
          );
        },
      );
    } catch (error) {
      final reason = error is OtpAuthException ? error.reason : null;
      emit(
        state.copyWith(
          status: PhoneEntryStatus.failure,
          clearRequestedChannel: true,
          message: _friendlyAsyncError(error),
          failureReason: reason,
          clearNavigation: true,
        ),
      );
    }
  }

  Future<void> restorePendingPhoneAuth() async {
    emit(
      state.copyWith(
        status: PhoneEntryStatus.restoringPending,
        clearRequestedChannel: true,
        clearMessage: true,
        clearNavigation: true,
        clearFailureReason: true,
      ),
    );
    final result = await _restorePendingPhoneAuth();
    result.when(
      success: (value) {
        emit(
          state.copyWith(
            status: PhoneEntryStatus.restoredPending,
            message: value.message,
            navigation: value.navigation,
            requestedChannel: 'whatsapp',
            clearFailureReason: true,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            status: PhoneEntryStatus.failure,
            clearRequestedChannel: true,
            message: failure.message,
            failureReason: otpAuthFailureReasonFromFailure(failure),
            clearNavigation: true,
          ),
        );
      },
    );
  }

  void clearTransientState() {
    emit(
      state.copyWith(
        status: PhoneEntryStatus.idle,
        clearRequestedChannel: true,
        clearMessage: true,
        clearNavigation: true,
        clearFailureReason: true,
      ),
    );
  }

  String _normalizePhoneDigits(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    final localDigits = digits.startsWith('92') && digits.length >= 12
        ? digits.substring(2)
        : digits;
    return localDigits.length > 10
        ? localDigits.substring(localDigits.length - 10)
        : localDigits;
  }

  String _friendlyAsyncError(Object error) {
    if (error is OtpAuthException) {
      return otpAuthFailureMessage(error.reason);
    }
    return 'We could not send the WhatsApp verification code. Please try again.';
  }
}
