import 'package:app/core/router/app_router.dart';
import 'package:app/features/auth/domain/entities/startup_target.dart';
import 'package:app/features/auth/domain/usecases/resolve_startup_target_usecase.dart';
import 'package:app/features/auth/presentation/cubit/splash_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockResolveStartupTargetUseCase extends Mock
    implements ResolveStartupTargetUseCase {}

void main() {
  group('SplashCubit', () {
    test('shows intro for normal startup targets', () async {
      final resolveStartupTarget = _MockResolveStartupTargetUseCase();
      when(() => resolveStartupTarget()).thenAnswer(
        (_) async => const StartupTarget(route: AppRouter.onboardingTwo),
      );

      final cubit = SplashCubit(resolveStartupTarget);
      await cubit.initialize();

      expect(cubit.state.status, SplashStatus.ready);
      expect(cubit.state.showIntro, isTrue);
      expect(cubit.state.target.route, AppRouter.onboardingTwo);
      await cubit.close();
    });

    test('skips intro for phone auth restore targets', () async {
      final resolveStartupTarget = _MockResolveStartupTargetUseCase();
      when(() => resolveStartupTarget()).thenAnswer(
        (_) async => const StartupTarget(
          route: AppRouter.loginSignupFiveOtpVerification,
          arguments: <String, dynamic>{'verificationId': 'id'},
        ),
      );

      final cubit = SplashCubit(resolveStartupTarget);
      await cubit.initialize();

      expect(cubit.state.status, SplashStatus.ready);
      expect(cubit.state.showIntro, isFalse);
      expect(
        cubit.state.target.route,
        AppRouter.loginSignupFiveOtpVerification,
      );
      await cubit.close();
    });
  });
}
