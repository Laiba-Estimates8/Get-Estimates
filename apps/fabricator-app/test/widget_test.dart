import 'dart:async';

import 'package:app/core/di/injector.dart';
import 'package:app/core/di/modules/past_projects_dependencies.dart';
import 'package:app/core/di/modules/subscription_dependencies.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/localization/app_localizations.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/auth/application/usecases/fabricator_auth_session_usecase.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/entities/auth_session_user.dart';
import 'package:app/features/profile/application/usecases/load_profile_usecase.dart';
import 'package:app/features/profile/application/usecases/remove_profile_photo_usecase.dart';
import 'package:app/features/profile/application/usecases/request_account_deletion_usecase.dart';
import 'package:app/features/profile/application/usecases/sign_out_usecase.dart';
import 'package:app/features/profile/application/usecases/update_profile_usecase.dart';
import 'package:app/features/profile/application/usecases/update_profile_photo_usecase.dart';
import 'package:app/features/profile/application/usecases/watch_profile_usecase.dart';
import 'package:app/features/profile/domain/entities/fabricator_profile.dart';
import 'package:app/features/profile/domain/entities/update_fabricator_profile_input.dart';
import 'package:app/features/profile/domain/repositories/profile_repository.dart';
import 'package:app/features/profile/presentation/cubit/edit_profile_cubit.dart';
import 'package:app/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/features/profile/presentation/pages/fabricator_edit_profile_page.dart';
import 'package:app/features/profile/presentation/pages/fabricator_profile_settings_page.dart';
import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:app/features/past_projects/domain/repositories/fabricator_past_projects_repository.dart';
import 'package:app/features/subscription/domain/entities/fabricator_subscription_view_data.dart';
import 'package:app/features/subscription/domain/repositories/fabricator_subscription_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockFabricatorAuthSessionUseCase extends Mock
    implements FabricatorAuthSessionUseCase {}

class _FakeProfileRepository implements ProfileRepository {
  static const profile = FabricatorProfile(
    userId: 'user-1',
    fullName: 'Ali Fabricator',
    phoneNumber: '+923001112233',
    email: 'ali@example.com',
    about: 'About',
    workCategoryCode: 'FWC-2',
    workCategoryLabel: 'Steel & Iron',
    hasPasswordProvider: true,
  );

  @override
  Future<Result<FabricatorProfile>> loadProfile({String? userId}) async {
    return const Success(profile);
  }

  @override
  Future<Result<FabricatorProfile>> loadPublicProfileBySlug(String slug) async {
    return const Success(profile);
  }

  @override
  Future<Result<void>> removeCurrentProfilePhoto() async {
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> requestCurrentAccountDeletion() async {
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> signOut() async {
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> updateCurrentProfile(
    UpdateFabricatorProfileInput input,
  ) async {
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> updateCurrentProfilePhoto(String localPath) async {
    return const Success<void>(null);
  }

  @override
  Stream<Result<FabricatorProfile>> watchProfile({String? userId}) async* {
    yield const Success(profile);
  }
}

class _FakePastProjectsRepository implements FabricatorPastProjectsRepository {
  @override
  Future<FabricatorPastProject?> loadProjectById(String projectId) async =>
      null;

  @override
  Future<void> reorderProjects(List<String> orderedIds) async {}

  @override
  Future<void> saveProject(FabricatorPastProject project) async {}

  @override
  Stream<List<FabricatorPastProject>> watchProjects() =>
      Stream.value(const <FabricatorPastProject>[]);
}

class _FakeSubscriptionRepository implements FabricatorSubscriptionRepository {
  static const _viewData = FabricatorSubscriptionViewData(
    uid: 'user-1',
    subscription: null,
    catalog: <String, dynamic>{},
    paymentConfig: <String, dynamic>{},
    paymentRequests: <Map<String, dynamic>>[],
    accountName: 'Ali Fabricator',
  );

  @override
  Future<Result<void>> ensureSubscriptionRecord() async =>
      const Success<void>(null);

  @override
  Future<Result<void>> submitPaymentProof({
    required String planId,
    required String planLabel,
    required String planInterval,
    required int amountPkr,
    required String payerName,
    required String localImagePath,
  }) async => const Success<void>(null);

  @override
  Future<Result<void>> updateCancelAtPeriodEnd(bool enabled) async =>
      const Success<void>(null);

  @override
  Stream<Result<FabricatorSubscriptionViewData>> watchViewData() =>
      Stream.value(const Success(_viewData));
}

Widget _buildTestApp({bool showBottomNav = true}) {
  final router = GoRouter(
    initialLocation: AppRouter.fabricatorProfile,
    routes: [
      GoRoute(
        path: AppRouter.fabricatorProfile,
        name: AppRouter.fabricatorProfile,
        builder: (context, state) =>
            FabricatorProfileSettingsPage(showBottomNav: showBottomNav),
      ),
      GoRoute(
        path: AppRouter.fabricatorEditProfile,
        name: AppRouter.fabricatorEditProfile,
        builder: (context, state) => const FabricatorEditProfilePage(),
      ),
    ],
  );

  return ScreenUtilInit(
    designSize: const Size(360, 690),
    minTextAdapt: true,
    splitScreenMode: true,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

void main() {
  testWidgets('embedded profile omits the fabricator navigation', (
    tester,
  ) async {
    await tester.pumpWidget(_buildTestApp(showBottomNav: false));
    await tester.pumpAndSettle();
    expect(find.byType(FabricatorBottomNav), findsNothing);
  });
  testWidgets('profile reloads after guest login on the same page', (
    tester,
  ) async {
    final auth = getIt<FabricatorAuthSessionUseCase>();
    final changes = StreamController<AuthSessionUser?>.broadcast();
    addTearDown(changes.close);
    when(() => auth.authenticatedUserChanges).thenAnswer((_) => changes.stream);
    when(
      () => auth.currentAccessState(),
    ).thenAnswer((_) async => FabricatorAuthAccessState.guest);
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();
    expect(find.text('Ali Fabricator'), findsNothing);

    when(
      () => auth.currentAccessState(),
    ).thenAnswer((_) async => FabricatorAuthAccessState.approved);
    changes.add(const AuthSessionUser(uid: 'user-1'));
    await tester.pumpAndSettle();
    expect(find.text('Ali Fabricator'), findsOneWidget);
    when(
      () => auth.currentAccessState(),
    ).thenAnswer((_) async => FabricatorAuthAccessState.guest);
    changes.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Ali Fabricator'), findsNothing);
  });

  setUp(() async {
    await resetDependencies();
    final repository = _FakeProfileRepository();
    final authSession = _MockFabricatorAuthSessionUseCase();
    when(() => authSession.isAuthenticated).thenReturn(true);
    when(
      () => authSession.currentAccessState(),
    ).thenAnswer((_) async => FabricatorAuthAccessState.approved);
    getIt.registerSingleton<FabricatorAuthSessionUseCase>(authSession);
    getIt.registerLazySingleton<ProfileRepository>(() => repository);
    getIt.registerLazySingleton<FabricatorPastProjectsRepository>(
      _FakePastProjectsRepository.new,
    );
    getIt.registerLazySingleton<FabricatorSubscriptionRepository>(
      _FakeSubscriptionRepository.new,
    );
    registerPastProjectsDependencies(getIt);
    registerSubscriptionDependencies(getIt);
    getIt.registerLazySingleton<LoadProfileUseCase>(
      () => LoadProfileUseCase(repository),
    );
    getIt.registerLazySingleton<WatchProfileUseCase>(
      () => WatchProfileUseCase(repository),
    );
    getIt.registerLazySingleton<UpdateProfileUseCase>(
      () => UpdateProfileUseCase(repository),
    );
    getIt.registerLazySingleton<UpdateProfilePhotoUseCase>(
      () => UpdateProfilePhotoUseCase(repository),
    );
    getIt.registerLazySingleton<RemoveProfilePhotoUseCase>(
      () => RemoveProfilePhotoUseCase(repository),
    );
    getIt.registerLazySingleton<SignOutUseCase>(
      () => SignOutUseCase(repository),
    );
    getIt.registerLazySingleton<RequestAccountDeletionUseCase>(
      () => RequestAccountDeletionUseCase(repository),
    );
    getIt.registerFactory<ProfileCubit>(
      () => ProfileCubit(
        getIt<WatchProfileUseCase>(),
        getIt<SignOutUseCase>(),
        getIt<RequestAccountDeletionUseCase>(),
      ),
    );
    getIt.registerFactory<EditProfileCubit>(
      () => EditProfileCubit(
        getIt<LoadProfileUseCase>(),
        getIt<UpdateProfileUseCase>(),
        getIt<UpdateProfilePhotoUseCase>(),
        getIt<RemoveProfilePhotoUseCase>(),
      ),
    );
  });

  tearDown(() async {
    await resetDependencies();
  });

  testWidgets('renders the fabricator profile screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Profile Settings'), findsOneWidget);
    expect(find.text('Fabricator'), findsOneWidget);
    expect(find.text('Contact Support'), findsOneWidget);
  });

  testWidgets('profile screen opens edit profile flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Your name'), findsOneWidget);
    expect(find.text('Phone number'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
  });
}
