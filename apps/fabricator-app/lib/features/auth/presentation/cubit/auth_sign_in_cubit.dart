import 'package:app/features/auth/application/models/auth_navigation_result.dart';
import 'package:app/features/auth/application/usecases/submit_sign_in_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum AuthSignInStatus { idle, submitting, success, failure }

@immutable
class AuthSignInState {
  const AuthSignInState({
    required this.status,
    this.errorMessage,
    this.navigation,
  });

  const AuthSignInState.initial() : this(status: AuthSignInStatus.idle);

  final AuthSignInStatus status;
  final String? errorMessage;
  final AuthNavigationResult? navigation;

  AuthSignInState copyWith({
    AuthSignInStatus? status,
    String? errorMessage,
    bool clearError = false,
    AuthNavigationResult? navigation,
    bool clearNavigation = false,
  }) {
    return AuthSignInState(
      status: status ?? this.status,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      navigation: clearNavigation ? null : navigation ?? this.navigation,
    );
  }
}

class AuthSignInCubit extends Cubit<AuthSignInState> {
  AuthSignInCubit(this._submitSignIn) : super(const AuthSignInState.initial());

  final SubmitSignInUseCase _submitSignIn;

  Future<void> signIn({
    required String tenDigitLocalPhone,
    required String password,
  }) async {
    emit(
      state.copyWith(
        status: AuthSignInStatus.submitting,
        clearError: true,
        clearNavigation: true,
      ),
    );
    final result = await _submitSignIn(
      tenDigitLocalPhone: tenDigitLocalPhone,
      password: password,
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
}
