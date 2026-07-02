import 'package:app/app/di/modules/authentication_dependencies.dart';
import 'package:app/app/di/modules/bid_project_dependencies.dart';
import 'package:app/app/di/modules/category_config_dependencies.dart';
import 'package:app/app/di/modules/core_dependencies.dart';
import 'package:app/app/di/modules/estimate_dependencies.dart';
import 'package:app/app/di/modules/inspiration_dependencies.dart';
import 'package:app/app/di/modules/messaging_dependencies.dart';
import 'package:app/app/di/modules/notification_dependencies.dart';
import 'package:app/app/di/modules/profile_dependencies.dart';
import 'package:app/app/di/modules/shell_dependencies.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:get_it/get_it.dart';

final GetIt getIt = GetIt.instance;

Future<void> configureDependencies() async {
  if (getIt.isRegistered<LocalStorageService>()) {
    return;
  }

  registerCoreDependencies(getIt);
  registerAuthenticationDependencies(getIt);
  registerShellDependencies(getIt);
  registerProfileDependencies(getIt);
  registerNotificationDependencies(getIt);
  registerBidProjectDependencies(getIt);
  registerMessagingDependencies(getIt);
  registerInspirationDependencies(getIt);
  registerEstimateDependencies(getIt);
  registerCategoryConfigDependencies(getIt);
}

Future<void> resetDependencies() {
  return getIt.reset();
}
