import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/usecases/restore_pending_phone_auth_usecase.dart';
import 'package:app/features/auth/application/usecases/start_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum PhoneEntryStatus {
  idle,
  sendingOtp,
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
    this.message,
    this.navigation,
  });

  const PhoneEntryState.initial()
    : this(
        status: PhoneEntryStatus.idle,
        fullName: '',
        flowKind: 'phone-signup',
      );

  final PhoneEntryStatus status;
  final String fullName;
  final String flowKind;
  final String? message;
  final AuthNavigationResult? navigation;

  PhoneEntryState copyWith({
    PhoneEntryStatus? status,
    String? fullName,
    String? flowKind,
    String? message,
    bool clearMessage = false,
    AuthNavigationResult? navigation,
    bool clearNavigation = false,
  }) {
    return PhoneEntryState(
      status: status ?? this.status,
      fullName: fullName ?? this.fullName,
      flowKind: flowKind ?? this.flowKind,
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
  }) {
    final draft = _loadDraft();
    emit(
      state.copyWith(
        fullName: draft.fullName.trim(),
        flowKind: flowKind,
        status: PhoneEntryStatus.idle,
        clearMessage: true,
        clearNavigation: true,
      ),
    );
    if (restoredPendingPhoneAuth) {
      restorePendingPhoneAuth();
    }
  }

  Future<void> sendOtp({required String phoneNumber}) async {
    final draft = _loadDraft();
    emit(
      state.copyWith(
        status: PhoneEntryStatus.sendingOtp,
        clearMessage: true,
        clearNavigation: true,
      ),
    );
    final result = await _startPhoneVerification(
      phoneNumber: phoneNumber,
      flow: state.flowKind,
      draft: draft,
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
            message: failure.message,
            clearNavigation: true,
          ),
        );
      },
    );
  }

  Future<void> restorePendingPhoneAuth() async {
    emit(
      state.copyWith(
        status: PhoneEntryStatus.restoringPending,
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
        clearMessage: true,
        clearNavigation: true,
      ),
    );
  }
}
