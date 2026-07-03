import 'package:app/core/router/app_router.dart';
import 'package:app/features/auth/domain/entities/startup_target.dart';
import 'package:app/features/auth/domain/usecases/resolve_startup_target_usecase.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum SplashStatus { loading, ready }

@immutable
class SplashState {
  const SplashState({
    required this.status,
    required this.showIntro,
    this.target = const StartupTarget(route: AppRouter.onboardingTwo),
  });

  const SplashState.initial()
    : this(status: SplashStatus.loading, showIntro: false);

  final SplashStatus status;
  final bool showIntro;
  final StartupTarget target;

  SplashState copyWith({
    SplashStatus? status,
    bool? showIntro,
    StartupTarget? target,
  }) {
    return SplashState(
      status: status ?? this.status,
      showIntro: showIntro ?? this.showIntro,
      target: target ?? this.target,
    );
  }
}

class SplashCubit extends Cubit<SplashState> {
  SplashCubit(this._resolveStartupTarget) : super(const SplashState.initial());

  final ResolveStartupTargetUseCase _resolveStartupTarget;

  Future<void> initialize() async {
    final target = await _resolveStartupTarget();
    emit(
      state.copyWith(
        status: SplashStatus.ready,
        target: target,
        showIntro: !target.isPhoneAuthRestore,
      ),
    );
  }
}
