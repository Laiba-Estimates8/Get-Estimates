import 'package:app/features/auth/application/usecases/fabricator_auth_session_usecase.dart';
import 'package:app/features/stories/application/usecases/publish_fabricator_story_usecase.dart';
import 'package:app/features/stories/application/usecases/watch_fabricator_active_story_usecase.dart';
import 'package:app/features/stories/data/services/fabricator_recent_gallery_service.dart';
import 'package:app/features/stories/data/services/fabricator_story_upload_preparer.dart';
import 'package:app/features/stories/presentation/cubit/fabricator_active_story_cubit.dart';
import 'package:app/features/stories/presentation/cubit/fabricator_story_capture_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';
import 'package:get_it/get_it.dart';

void registerStoryDependencies(GetIt getIt) {
  if (!getIt.isRegistered<StoriesRepository>()) {
    getIt.registerLazySingleton<StoriesRepository>(
      () => FirebaseStoriesRepository(
        auth: getIt<FirebaseAuth>(),
        firestore: getIt<FirebaseFirestore>(),
        storage: getIt<FirebaseStorage>(),
      ),
    );
  }
  if (!getIt.isRegistered<PublishFabricatorStoryUseCase>()) {
    getIt.registerLazySingleton<PublishFabricatorStoryUseCase>(
      () => PublishFabricatorStoryUseCase(
        getIt<StoriesRepository>(),
        getIt<FabricatorStoryUploadPreparer>(),
      ),
    );
  }
  if (!getIt.isRegistered<WatchFabricatorActiveStoryUseCase>()) {
    getIt.registerLazySingleton<WatchFabricatorActiveStoryUseCase>(
      () => WatchFabricatorActiveStoryUseCase(
        getIt<FabricatorAuthSessionUseCase>(),
        getIt<StoriesRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<FabricatorRecentGalleryService>()) {
    getIt.registerLazySingleton<FabricatorRecentGalleryService>(
      FabricatorRecentGalleryService.new,
    );
  }
  if (!getIt.isRegistered<FabricatorStoryUploadPreparer>()) {
    getIt.registerLazySingleton<FabricatorStoryUploadPreparer>(
      FabricatorStoryUploadPreparer.new,
    );
  }
  if (!getIt.isRegistered<FabricatorStoryCaptureCubit>()) {
    getIt.registerFactory<FabricatorStoryCaptureCubit>(
      () => FabricatorStoryCaptureCubit(
        getIt<PublishFabricatorStoryUseCase>(),
        getIt<FabricatorRecentGalleryService>(),
      ),
    );
  }
  if (!getIt.isRegistered<FabricatorActiveStoryCubit>()) {
    getIt.registerFactory<FabricatorActiveStoryCubit>(
      () => FabricatorActiveStoryCubit(
        getIt<WatchFabricatorActiveStoryUseCase>(),
      ),
    );
  }
}
