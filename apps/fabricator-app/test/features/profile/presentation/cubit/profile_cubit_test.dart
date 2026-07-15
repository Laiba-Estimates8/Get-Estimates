import 'package:app/core/result/result.dart';
import 'package:app/features/profile/application/usecases/request_account_deletion_usecase.dart';
import 'package:app/features/profile/application/usecases/sign_out_usecase.dart';
import 'package:app/features/profile/application/usecases/watch_profile_usecase.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/repositories/profile_repository.dart';
import 'package:app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  late _MockProfileRepository repository;

  setUp(() {
    repository = _MockProfileRepository();
  });

  ProfileCubit buildCubit() {
    return ProfileCubit(
      WatchProfileUseCase(repository),
      SignOutUseCase(repository),
      RequestAccountDeletionUseCase(repository),
    );
  }

  test('loads cached/live profile data through the watch use case', () async {
    when(
      () => repository.watchProfile(userId: any(named: 'userId')),
    ).thenAnswer(
      (_) => Stream.value(
        const Success(
          FabricatorProfile(
            userId: 'user-1',
            fullName: 'Ali Fabricator',
            phoneNumber: '+923001112233',
            email: 'ali@example.com',
            about: 'About',
            workCategoryCode: 'FWC-2',
            workCategoryLabel: 'Steel & Iron',
            hasPasswordProvider: true,
          ),
        ),
      ),
    );

    final cubit = buildCubit();
    await cubit.initialize();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.profile?.displayName, 'Ali Fabricator');
    await cubit.close();
  });

  test('emits signed-out action after successful logout', () async {
    when(
      () => repository.signOut(),
    ).thenAnswer((_) async => const Success<void>(null));

    final cubit = buildCubit();
    await cubit.signOut();

    expect(cubit.state.processing, isFalse);
    expect(cubit.state.action, ProfileAction.signedOut);
    await cubit.close();
  });
}
