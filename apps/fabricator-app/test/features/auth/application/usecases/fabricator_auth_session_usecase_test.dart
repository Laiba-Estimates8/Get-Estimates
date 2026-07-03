import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/application/usecases/fabricator_auth_session_usecase.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/repositories/auth_route_repository.dart';
import 'package:app/features/auth/domain/repositories/auth_session_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalStorageService extends Mock implements LocalStorageService {}

class _MockAuthSessionRepository extends Mock implements AuthSessionRepository {}

class _MockAuthRouteRepository extends Mock implements AuthRouteRepository {}

class _MockUser extends Mock implements User {}

void main() {
  group('FabricatorAuthSessionUseCase', () {
    test('returns pendingOtp when pending phone auth exists', () async {
      final localStorage = _MockLocalStorageService();
      final sessionRepository = _MockAuthSessionRepository();
      final routeRepository = _MockAuthRouteRepository();

      when(() => localStorage.ensureInitialized()).thenAnswer((_) async {});
      when(
        () => localStorage.getPendingPhoneAuth(),
      ).thenReturn(
        const PendingPhoneAuthSession(
          phoneNumber: '+923001112233',
          flow: 'phone-signup',
          fullName: '',
          city: '',
          startedAtMs: 1,
          allowProfileCompletion: true,
          verificationId: 'verification-id',
        ),
      );

      final useCase = FabricatorAuthSessionUseCase(
        localStorage,
        sessionRepository,
        routeRepository,
      );

      final result = await useCase.currentAccessState();
      expect(result, FabricatorAuthAccessState.pendingOtp);
    });

    test('returns guest when no user is signed in', () async {
      final localStorage = _MockLocalStorageService();
      final sessionRepository = _MockAuthSessionRepository();
      final routeRepository = _MockAuthRouteRepository();

      when(() => localStorage.ensureInitialized()).thenAnswer((_) async {});
      when(() => localStorage.getPendingPhoneAuth()).thenReturn(null);
      when(() => sessionRepository.currentUser).thenReturn(null);

      final useCase = FabricatorAuthSessionUseCase(
        localStorage,
        sessionRepository,
        routeRepository,
      );

      final result = await useCase.currentAccessState();
      expect(result, FabricatorAuthAccessState.guest);
    });

    test('returns approvalRejected for rejected signed-in user', () async {
      final localStorage = _MockLocalStorageService();
      final sessionRepository = _MockAuthSessionRepository();
      final routeRepository = _MockAuthRouteRepository();
      final user = _MockUser();

      when(() => localStorage.ensureInitialized()).thenAnswer((_) async {});
      when(() => localStorage.getPendingPhoneAuth()).thenReturn(null);
      when(() => sessionRepository.currentUser).thenReturn(user);
      when(() => user.uid).thenReturn('fabricator-uid');
      when(
        () => routeRepository.accessStateForCurrentUser(uid: 'fabricator-uid'),
      ).thenAnswer((_) async => FabricatorAuthAccessState.approvalRejected);

      final useCase = FabricatorAuthSessionUseCase(
        localStorage,
        sessionRepository,
        routeRepository,
      );

      final result = await useCase.currentAccessState();
      expect(result, FabricatorAuthAccessState.approvalRejected);
    });
  });
}
