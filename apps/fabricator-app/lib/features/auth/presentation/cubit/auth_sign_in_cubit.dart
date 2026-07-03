import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/usecases/submit_sign_in_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum AuthSignInStatus { idle, submitting, success, failure }

@immutable
class AuthSignInState {
  const AuthSignInState({
    required this.status,
    required this.phoneDigits,
    required this.password,
    required this.hasAcceptedTerms,
    required this.obscurePassword,
    this.errorMessage,
    this.navigation,
  });

  const AuthSignInState.initial()
    : this(
        status: AuthSignInStatus.idle,
        phoneDigits: '',
        password: '',
        hasAcceptedTerms: true,
        obscurePassword: true,
      );

  final AuthSignInStatus status;
  final String phoneDigits;
  final String password;
  final bool hasAcceptedTerms;
  final bool obscurePassword;
  final String? errorMessage;
  final AuthNavigationResult? navigation;

  bool get isSubmitting => status == AuthSignInStatus.submitting;
  bool get canSubmit =>
      hasAcceptedTerms &&
      phoneDigits.length == 10 &&
      password.trim().isNotEmpty;

  AuthSignInState copyWith({
    AuthSignInStatus? status,
    String? phoneDigits,
    String? password,
    bool? hasAcceptedTerms,
    bool? obscurePassword,
    String? errorMessage,
    bool clearError = false,
    AuthNavigationResult? navigation,
    bool clearNavigation = false,
  }) {
    return AuthSignInState(
      status: status ?? this.status,
      phoneDigits: phoneDigits ?? this.phoneDigits,
      password: password ?? this.password,
      hasAcceptedTerms: hasAcceptedTerms ?? this.hasAcceptedTerms,
      obscurePassword: obscurePassword ?? this.obscurePassword,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      navigation: clearNavigation ? null : navigation ?? this.navigation,
    );
  }
}

class AuthSignInCubit extends Cubit<AuthSignInState> {
  AuthSignInCubit(this._submitSignIn) : super(const AuthSignInState.initial());

  final SubmitSignInUseCase _submitSignIn;

  void updatePhoneInput(String rawValue) {
    emit(
      state.copyWith(
        phoneDigits: _normalizePhoneDigits(rawValue),
        clearError: true,
        status: AuthSignInStatus.idle,
      ),
    );
  }

  void updatePassword(String password) {
    emit(
      state.copyWith(
        password: password,
        clearError: true,
        status: AuthSignInStatus.idle,
      ),
    );
  }

  void setAcceptedTerms(bool value) {
    emit(state.copyWith(hasAcceptedTerms: value));
  }

  void togglePasswordVisibility() {
    emit(state.copyWith(obscurePassword: !state.obscurePassword));
  }

  Future<void> signIn() async {
    if (!state.canSubmit || state.isSubmitting) return;
    emit(
      state.copyWith(
        status: AuthSignInStatus.submitting,
        clearError: true,
        clearNavigation: true,
      ),
    );
    final result = await _submitSignIn(
      tenDigitLocalPhone: state.phoneDigits,
      password: state.password.trim(),
    );
    result.when(
      success: (navigation) {
        emit(
          state.copyWith(
            status: AuthSignInStatus.success,
            navigation: navigation,
            clearError: true,
          ),
        );
      },
      failure: (failure) {
        emit(
          state.copyWith(
            status: AuthSignInStatus.failure,
            errorMessage: failure.message,
            clearNavigation: true,
          ),
        );
      },
    );
  }

  void clearNavigation() {
    emit(state.copyWith(clearNavigation: true));
  }

  void clearError() {
    emit(state.copyWith(clearError: true, status: AuthSignInStatus.idle));
  }

  String _normalizePhoneDigits(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return digits.length > 10 ? digits.substring(0, 10) : digits;
  }
}
