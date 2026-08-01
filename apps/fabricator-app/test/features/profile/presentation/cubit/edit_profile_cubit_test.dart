import 'package:app/core/result/result.dart';
import 'package:app/features/profile/application/usecases/load_profile_usecase.dart';
import 'package:app/features/profile/application/usecases/remove_profile_photo_usecase.dart';
import 'package:app/features/profile/application/usecases/update_profile_usecase.dart';
import 'package:app/features/profile/application/usecases/update_profile_photo_usecase.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/entities/update_fabricator_profile_input.dart';
import 'package:app/features/profile/domain/repositories/profile_repository.dart';
import 'package:app/features/profile/presentation/cubit/edit_profile_cubit.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  late _MockProfileRepository repository;

  setUpAll(() {
    registerFallbackValue(
      const UpdateFabricatorProfileInput(
        fullName: '',
        phoneNumber: '',
        email: '',
        about: '',
        city: '',
        currentPassword: '',
        newPassword: '',
        confirmPassword: '',
      ),
    );
  });

  setUp(() {
    repository = _MockProfileRepository();
  });

  EditProfileCubit buildCubit() {
    return EditProfileCubit(
      LoadProfileUseCase(repository),
      UpdateProfileUseCase(repository),
      UpdateProfilePhotoUseCase(repository),
      RemoveProfilePhotoUseCase(repository),
    );
  }

  const profile = FabricatorProfile(
    userId: 'user-1',
    fullName: 'Ali Fabricator',
    phoneNumber: '+923001112233',
    email: 'ali@example.com',
    about: 'About',
    workCategoryCode: 'FWC-2',
    workCategoryLabel: 'Steel & Iron',
    hasPasswordProvider: true,
  );

  blocTest<EditProfileCubit, EditProfileState>(
    'loads profile details on initialize',
    build: () {
      when(
        () => repository.loadProfile(userId: any(named: 'userId')),
      ).thenAnswer((_) async => const Success(profile));
      return buildCubit();
    },
    act: (cubit) => cubit.initialize(),
    expect: () => [
      isA<EditProfileState>().having((state) => state.loading, 'loading', true),
      isA<EditProfileState>()
          .having((state) => state.loading, 'loading', false)
          .having(
            (state) => state.profile?.displayName,
            'name',
            'Ali Fabricator',
          ),
    ],
  );

  blocTest<EditProfileCubit, EditProfileState>(
    'saves and refreshes the profile through use cases',
    build: () {
      when(
        () => repository.updateCurrentProfile(any()),
      ).thenAnswer((_) async => const Success<void>(null));
      when(
        () => repository.loadProfile(userId: any(named: 'userId')),
      ).thenAnswer((_) async => const Success(profile));
      return buildCubit();
    },
    act: (cubit) => cubit.save(
      const UpdateFabricatorProfileInput(
        fullName: 'Ali Fabricator',
        phoneNumber: '+923001112233',
        email: 'ali@example.com',
        about: 'About',
        city: 'Lahore',
        currentPassword: '',
        newPassword: '',
        confirmPassword: '',
      ),
    ),
    expect: () => [
      isA<EditProfileState>().having((state) => state.saving, 'saving', true),
      isA<EditProfileState>()
          .having((state) => state.saving, 'saving', false)
          .having(
            (state) => state.successAction,
            'successAction',
            EditProfileSuccessAction.saveProfile,
          )
          .having(
            (state) => state.profile?.displayName,
            'name',
            'Ali Fabricator',
          ),
    ],
  );
}
