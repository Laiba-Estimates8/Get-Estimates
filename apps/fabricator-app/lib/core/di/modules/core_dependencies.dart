import 'package:app/core/storage/local_storage_service.dart';
import 'package:get_it/get_it.dart';

void registerCoreDependencies(GetIt getIt) {
  if (!getIt.isRegistered<LocalStorageService>()) {
    getIt.registerLazySingleton<LocalStorageService>(
      () => LocalStorageService.instance,
    );
  }
}

