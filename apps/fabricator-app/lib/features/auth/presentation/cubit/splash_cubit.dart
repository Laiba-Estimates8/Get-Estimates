import 'package:app/core/services/firebase_app_bootstrap.dart';
import 'package:app/features/auth/domain/entities/startup_target.dart';
import 'package:app/features/auth/domain/usecases/resolve_startup_target_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum SplashStatus { loading, ready, failed }

@immutable
class SplashState {
  const SplashState({
    required this.status,
    required this.showIntro,
    this.target = const StartupTarget(
      destination: StartupDestination.onboarding,
    ),
    this.failureCode,
  });

  const SplashState.initial()
    : this(status: SplashStatus.loading, showIntro: false);

  final SplashStatus status;
  final bool showIntro;
  final StartupTarget target;
  final String? failureCode;

  SplashState copyWith({
    SplashStatus? status,
    bool? showIntro,
    StartupTarget? target,
    String? failureCode,
  }) {
    return SplashState(
      status: status ?? this.status,
      showIntro: showIntro ?? this.showIntro,
      target: target ?? this.target,
      failureCode: failureCode ?? this.failureCode,
    );
  }
}

class SplashCubit extends Cubit<SplashState> {
  SplashCubit(this._resolveStartupTarget) : super(const SplashState.initial());

  final ResolveStartupTargetUseCase _resolveStartupTarget;

  Future<void> initialize() async {
    emit(const SplashState.initial());
    try {
      final target = await _resolveStartupTarget();
      emit(
        state.copyWith(
          status: SplashStatus.ready,
          target: target,
          showIntro: !target.isPhoneAuthRestore,
        ),
      );
    } on FirebaseBootstrapException catch (error) {
      emit(
        state.copyWith(status: SplashStatus.failed, failureCode: error.code),
      );
    }
  }

  Future<void> retry() async {
    await FirebaseAppBootstrap.retry();
    await initialize();
  }
}
