import 'package:app/features/auth/domain/repositories/auth_flow_repository.dart';
import 'package:app/features/auth/domain/usecases/set_auth_logged_in_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthFlowRepository extends Mock implements AuthFlowRepository {}

void main() {
  late _MockAuthFlowRepository repository;
  late SetAuthLoggedInUseCase useCase;

  setUp(() {
    repository = _MockAuthFlowRepository();
    useCase = SetAuthLoggedInUseCase(repository);
    when(() => repository.setLoggedIn(any())).thenAnswer((_) async {});
    when(
      () => repository.setHasAuthenticatedAccount(any()),
    ).thenAnswer((_) async {});
  });

  test('marks account history after successful authentication', () async {
    await useCase(true);

    verify(() => repository.setLoggedIn(true)).called(1);
    verify(() => repository.setHasAuthenticatedAccount(true)).called(1);
  });

  test('does not erase account history when marking a logout', () async {
    await useCase(false);

    verify(() => repository.setLoggedIn(false)).called(1);
    verifyNever(() => repository.setHasAuthenticatedAccount(any()));
  });
}
