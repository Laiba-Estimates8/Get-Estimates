import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/usecases/restore_pending_phone_auth_usecase.dart';
import 'package:app/features/auth/application/usecases/start_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
    );
  }
}

class PhoneEntryCubit extends Cubit<PhoneEntryState> {
  PhoneEntryCubit(
    this._loadDraft,
    this._startPhoneVerification,
    this._restorePendingPhoneAuth,
  ) : super(const PhoneEntryState.initial());

  final LoadAuthSignUpDraftUseCase _loadDraft;
  final StartPhoneVerificationUseCase _startPhoneVerification;
  final RestorePendingPhoneAuthUseCase _restorePendingPhoneAuth;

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

  Future<void> sendOtp() async {
    if (!state.canSend) return;
    await sendOtpForChannel('whatsapp');
  }

  Future<void> sendOtpForChannel(String preferredChannel) async {
    if (!state.canSend) return;
    final draft = _loadDraft();
    final phoneNumber = '+92${state.phoneDigits}';
    emit(
      state.copyWith(
        status: PhoneEntryStatus.requestingOtp,
        requestedChannel: preferredChannel,
        clearMessage: true,
        clearNavigation: true,
      ),
    );
    try {
      final result = await _startPhoneVerification(
        phoneNumber: phoneNumber,
        flow: state.flowKind,
        draft: draft,
        allowGuestProfileCompletion: state.allowGuestProfileCompletion,
        preferredChannel: preferredChannel,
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
            ),
          );
        },
        failure: (failure) {
          emit(
            state.copyWith(
              status: PhoneEntryStatus.failure,
              clearRequestedChannel: true,
              message: failure.message,
              clearNavigation: true,
            ),
          );
        },
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: PhoneEntryStatus.failure,
          clearRequestedChannel: true,
          message: _friendlyAsyncError(error),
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
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
              status: PhoneEntryStatus.failure,
              clearRequestedChannel: true,
              message: failure.message,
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
    if (error is FirebaseFunctionsException) {
      final message = error.message?.trim() ?? '';
      return message.isNotEmpty
          ? message
          : 'We could not send the OTP right now. Please try again.';
    }
    if (error is FirebaseAuthException) {
      return error.message?.trim().isNotEmpty == true
          ? error.message!.trim()
          : 'We could not verify this phone number. Please try again.';
    }
    final message = error.toString().replaceFirst('Exception: ', '').trim();
    return message.isNotEmpty
        ? message
        : 'We could not send the OTP right now. Please try again.';
  }
}
