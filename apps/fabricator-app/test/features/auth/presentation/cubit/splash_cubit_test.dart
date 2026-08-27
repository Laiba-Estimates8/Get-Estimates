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
        (_) async =>
            const StartupTarget(destination: StartupDestination.onboarding),
      );

      final cubit = SplashCubit(resolveStartupTarget);
      await cubit.initialize();

      expect(cubit.state.status, SplashStatus.ready);
      expect(cubit.state.showIntro, isTrue);
      expect(cubit.state.target.destination, StartupDestination.onboarding);
      await cubit.close();
    });

    test('shows intro for home preview startup target', () async {
      final resolveStartupTarget = _MockResolveStartupTargetUseCase();
      when(() => resolveStartupTarget()).thenAnswer(
        (_) async =>
            const StartupTarget(destination: StartupDestination.homePreview),
      );

      final cubit = SplashCubit(resolveStartupTarget);
      await cubit.initialize();

      expect(cubit.state.status, SplashStatus.ready);
      expect(cubit.state.showIntro, isTrue);
      expect(cubit.state.target.destination, StartupDestination.homePreview);
      await cubit.close();
    });

    test('shows intro before routing directly to role selection', () async {
      final resolveStartupTarget = _MockResolveStartupTargetUseCase();
      when(() => resolveStartupTarget()).thenAnswer(
        (_) async =>
            const StartupTarget(destination: StartupDestination.roleSelection),
      );

      final cubit = SplashCubit(resolveStartupTarget);
      await cubit.initialize();

      expect(cubit.state.status, SplashStatus.ready);
      expect(cubit.state.showIntro, isTrue);
      expect(cubit.state.target.destination, StartupDestination.roleSelection);
      await cubit.close();
    });
  });
}
