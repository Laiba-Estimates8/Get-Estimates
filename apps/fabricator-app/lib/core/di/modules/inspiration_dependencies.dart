import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_details_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_preview_slides_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/toggle_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_datasource.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_repository_impl.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_wishlist_repository_impl.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_wishlist_repository.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_product_details_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get_it/get_it.dart';

void registerInspirationDependencies(GetIt getIt) {
  if (!getIt.isRegistered<InspirationGalleryLocalDataSource>()) {
    getIt.registerLazySingleton<InspirationGalleryLocalDataSource>(
      InspirationGalleryLocalDataSource.new,
    );
  }
  if (!getIt.isRegistered<InspirationGalleryRemoteDataSource>()) {
    getIt.registerLazySingleton<InspirationGalleryRemoteDataSource>(
      () => InspirationGalleryRemoteDataSource(getIt<FirebaseFirestore>()),
    );
  }
  if (!getIt.isRegistered<InspirationGalleryRepository>()) {
    getIt.registerLazySingleton<InspirationGalleryRepository>(
      () => InspirationGalleryRepositoryImpl(
        getIt<InspirationGalleryRemoteDataSource>(),
        getIt<InspirationGalleryLocalDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<InspirationWishlistRepository>()) {
    getIt.registerLazySingleton<InspirationWishlistRepository>(
      () => InspirationWishlistRepositoryImpl(
        getIt<InspirationGalleryLocalDataSource>(),
      ),
    );
  }
  if (!getIt.isRegistered<LoadInspirationGalleryUseCase>()) {
    getIt.registerLazySingleton<LoadInspirationGalleryUseCase>(
      () =>
          LoadInspirationGalleryUseCase(getIt<InspirationGalleryRepository>()),
    );
  }
  if (!getIt.isRegistered<LoadInspirationPreviewSlidesUseCase>()) {
    getIt.registerLazySingleton<LoadInspirationPreviewSlidesUseCase>(
      () => LoadInspirationPreviewSlidesUseCase(
        getIt<InspirationGalleryRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<WatchInspirationWishlistUseCase>()) {
    getIt.registerLazySingleton<WatchInspirationWishlistUseCase>(
      () => WatchInspirationWishlistUseCase(
        getIt<InspirationWishlistRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<ToggleInspirationWishlistUseCase>()) {
    getIt.registerLazySingleton<ToggleInspirationWishlistUseCase>(
      () => ToggleInspirationWishlistUseCase(
        getIt<InspirationWishlistRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<BuildInspirationProductDetailsUseCase>()) {
    getIt.registerLazySingleton<BuildInspirationProductDetailsUseCase>(
      BuildInspirationProductDetailsUseCase.new,
    );
  }
  if (!getIt.isRegistered<InspirationGalleryCubit>()) {
    getIt.registerFactory<InspirationGalleryCubit>(
      () => InspirationGalleryCubit(
        getIt<LoadInspirationGalleryUseCase>(),
        getIt<WatchInspirationWishlistUseCase>(),
        getIt<ToggleInspirationWishlistUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<InspirationProductDetailsCubit>()) {
    getIt.registerFactory<InspirationProductDetailsCubit>(
      () => InspirationProductDetailsCubit(
        getIt<BuildInspirationProductDetailsUseCase>(),
        getIt<WatchInspirationWishlistUseCase>(),
        getIt<ToggleInspirationWishlistUseCase>(),
      ),
    );
  }
}
