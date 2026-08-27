import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/features/auth/data/datasources/auth_flow_local_datasource.dart';
import 'package:app/features/auth/data/repositories/auth_flow_repository_impl.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalStorageService extends Mock implements LocalStorageService {}

void main() {
  late _MockLocalStorageService localStorageService;
  late AuthFlowRepositoryImpl repository;

  setUp(() {
    localStorageService = _MockLocalStorageService();
    repository = AuthFlowRepositoryImpl(
      AuthFlowLocalDataSource(localStorageService),
    );

    when(
      () => localStorageService.savePendingPhoneAuth(
        phoneNumber: any(named: 'phoneNumber'),
        flow: any(named: 'flow'),
        fullName: any(named: 'fullName'),
        city: any(named: 'city'),
        allowProfileCompletion: any(named: 'allowProfileCompletion'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => localStorageService.updatePendingPhoneAuthVerificationId(any()),
    ).thenAnswer((_) async {});
    when(
      () => localStorageService.clearPendingPhoneAuth(),
    ).thenAnswer((_) async {});
    when(
      () => localStorageService.setIsLoggedIn(any()),
    ).thenAnswer((_) async {});
    when(
      () => localStorageService.setHasAuthenticatedAccount(any()),
    ).thenAnswer((_) async {});
    when(
      () => localStorageService.setSelectedAuthRole(any()),
    ).thenAnswer((_) async {});
  });

  test(
    'stores and reloads the sign-up draft through the feature repository',
    () async {
      const draft = AuthSignUpDraft(
        fullName: 'Ali Fabricator',
        city: 'Lahore',
        phoneNumber: '+923001112233',
        password: 'pass1234',
      );

      await repository.saveDraft(draft);

      expect(repository.loadDraft().fullName, 'Ali Fabricator');
      expect(repository.loadDraft().city, 'Lahore');
      expect(repository.loadDraft().phoneNumber, '+923001112233');
      expect(repository.loadDraft().password, 'pass1234');
      verify(
        () => localStorageService.setSelectedAuthRole('fabricator'),
      ).called(1);
    },
  );

  test(
    'maps pending phone verification from local storage into a domain entity',
    () {
      when(() => localStorageService.getPendingPhoneAuth()).thenReturn(
        const PendingPhoneAuthSession(
          phoneNumber: '+923001112233',
          flow: 'phone-signup',
          fullName: 'Ali Fabricator',
          city: 'Lahore',
          startedAtMs: 123456,
          allowProfileCompletion: false,
          verificationId: 'verification-1',
        ),
      );

      final session = repository.loadPendingPhoneVerification();

      expect(session, isNotNull);
      expect(session!.phoneNumber, '+923001112233');
      expect(session.flow, 'phone-signup');
      expect(session.fullName, 'Ali Fabricator');
      expect(session.city, 'Lahore');
      expect(session.verificationId, 'verification-1');
      expect(session.hasVerificationId, isTrue);
    },
  );

  test('persists account history through the feature repository', () async {
    await repository.setHasAuthenticatedAccount(true);

    verify(
      () => localStorageService.setHasAuthenticatedAccount(true),
    ).called(1);
  });
}
