import 'package:app/core/result/result.dart';
import 'package:app/features/shell/application/usecases/watch_fabricator_shell_usecase.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_snapshot.dart';
import 'package:app/features/shell/domain/repositories/fabricator_shell_repository.dart';
import 'package:app/features/shell/presentation/cubit/fabricator_shell_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFabricatorShellRepository extends Mock
    implements FabricatorShellRepository {}

void main() {
  late _MockFabricatorShellRepository repository;

  setUp(() {
    repository = _MockFabricatorShellRepository();
  });

  test('loads shell snapshot through the shell watch use case', () async {
    when(() => repository.watchShellSnapshot()).thenAnswer(
      (_) => Stream.value(
        const Success(
          FabricatorShellSnapshot(
            availability: FabricatorShellAvailability.available,
            currentUserId: 'fab-1',
            displayName: 'Areeb Fabricator',
            profileImageUrl: '',
          ),
        ),
      ),
    );

    final cubit = FabricatorShellCubit(WatchFabricatorShellUseCase(repository));
    await cubit.start();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.snapshot.currentUserId, 'fab-1');
    expect(cubit.state.snapshot.displayName, 'Areeb Fabricator');
    await cubit.close();
  });
}
