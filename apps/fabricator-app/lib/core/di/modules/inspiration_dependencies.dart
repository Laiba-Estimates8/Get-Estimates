import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_gallery_route_context_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_gallery_view_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_details_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_details_route_args_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/build_inspiration_product_selection_action_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/refresh_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_preview_slides_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_inspiration_carousel_page_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/toggle_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/application/usecases/warm_inspiration_gallery_usecase.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart';
import 'package:app/features/inspiration_gallery/data/datasources/inspiration_gallery_remote_datasource.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_gallery_repository_impl.dart';
import 'package:app/features/inspiration_gallery/data/repositories/inspiration_wishlist_repository_impl.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_gallery_repository.dart';
import 'package:app/features/inspiration_gallery/domain/repositories/inspiration_wishlist_repository.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart';
import 'package:app/features/inspiration_gallery/presentation/cubit/inspiration_product_details_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:app/features/inspiration_gallery/application/usecases/load_carousel_product_usecase.dart';
import 'package:app/features/inspiration_gallery/data/repositories/carousel_product_repository_impl.dart';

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
        currentUserId: () => getIt<FirebaseAuth>().currentUser?.uid,
        authChanges: getIt<FirebaseAuth>().authStateChanges().map(
          (user) => user?.uid,
        ),
      ),
      dispose: (repository) =>
          (repository as InspirationWishlistRepositoryImpl).dispose(),
    );
  }
  if (!getIt.isRegistered<LoadInspirationGalleryUseCase>()) {
    getIt.registerLazySingleton<LoadInspirationGalleryUseCase>(
      () =>
          LoadInspirationGalleryUseCase(getIt<InspirationGalleryRepository>()),
    );
  }
  if (!getIt.isRegistered<WatchInspirationGalleryUseCase>()) {
    getIt.registerLazySingleton<WatchInspirationGalleryUseCase>(
      () =>
          WatchInspirationGalleryUseCase(getIt<InspirationGalleryRepository>()),
    );
  }
  if (!getIt.isRegistered<RefreshInspirationGalleryUseCase>()) {
    getIt.registerLazySingleton<RefreshInspirationGalleryUseCase>(
      () => RefreshInspirationGalleryUseCase(
        getIt<InspirationGalleryRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<WarmInspirationGalleryUseCase>()) {
    getIt.registerLazySingleton<WarmInspirationGalleryUseCase>(
      () =>
          WarmInspirationGalleryUseCase(getIt<InspirationGalleryRepository>()),
    );
  }
  if (!getIt.isRegistered<LoadInspirationPreviewSlidesUseCase>()) {
    getIt.registerLazySingleton<LoadInspirationPreviewSlidesUseCase>(
      () => LoadInspirationPreviewSlidesUseCase(
        getIt<InspirationGalleryRepository>(),
      ),
    );
  }
  if (!getIt.isRegistered<LoadInspirationCarouselPageUseCase>()) {
    getIt.registerLazySingleton<LoadInspirationCarouselPageUseCase>(
      () => LoadInspirationCarouselPageUseCase(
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
  if (!getIt.isRegistered<BuildInspirationGalleryRouteContextUseCase>()) {
    getIt.registerLazySingleton<BuildInspirationGalleryRouteContextUseCase>(
      BuildInspirationGalleryRouteContextUseCase.new,
    );
  }
  if (!getIt.isRegistered<BuildInspirationGalleryViewUseCase>()) {
    getIt.registerLazySingleton<BuildInspirationGalleryViewUseCase>(
      BuildInspirationGalleryViewUseCase.new,
    );
  }
  if (!getIt.isRegistered<BuildInspirationProductDetailsRouteArgsUseCase>()) {
    getIt.registerLazySingleton<BuildInspirationProductDetailsRouteArgsUseCase>(
      BuildInspirationProductDetailsRouteArgsUseCase.new,
    );
  }
  if (!getIt.isRegistered<BuildInspirationProductSelectionActionUseCase>()) {
    getIt.registerLazySingleton<BuildInspirationProductSelectionActionUseCase>(
      BuildInspirationProductSelectionActionUseCase.new,
    );
  }
  if (!getIt.isRegistered<InspirationGalleryCubit>()) {
    getIt.registerFactory<InspirationGalleryCubit>(
      () => InspirationGalleryCubit(
        getIt<BuildInspirationGalleryRouteContextUseCase>(),
        getIt<BuildInspirationGalleryViewUseCase>(),
        getIt<BuildInspirationProductDetailsRouteArgsUseCase>(),
        getIt<LoadInspirationGalleryUseCase>(),
        getIt<WatchInspirationWishlistUseCase>(),
        getIt<ToggleInspirationWishlistUseCase>(),
        watchGallery: getIt<WatchInspirationGalleryUseCase>(),
        refreshGallery: getIt<RefreshInspirationGalleryUseCase>(),
      ),
    );
  }
  if (!getIt.isRegistered<InspirationProductDetailsCubit>()) {
    getIt.registerFactory<InspirationProductDetailsCubit>(
      () => InspirationProductDetailsCubit(
        getIt<BuildInspirationProductDetailsUseCase>(),
        getIt<BuildInspirationProductSelectionActionUseCase>(),
        getIt<WatchInspirationWishlistUseCase>(),
        getIt<ToggleInspirationWishlistUseCase>(),
        loadCarouselProduct: LoadCarouselProductUseCase(
          CarouselProductRepositoryImpl(),
        ),
      ),
    );
  }
}
