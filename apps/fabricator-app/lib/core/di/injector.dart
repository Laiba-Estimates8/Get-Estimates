import 'package:app/core/di/core_module.dart';
import 'package:app/core/di/feature_modules.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:get_it/get_it.dart';

final GetIt getIt = GetIt.instance;

Future<void> configureDependencies() async {
  if (getIt.isRegistered<LocalStorageService>()) {
    return;
  }

  registerCoreModule(getIt);
  registerFeatureModules(getIt);
}

Future<void> resetDependencies() {
  return getIt.reset();
}
