import 'package:app/core/di/modules/auth_dependencies.dart';
import 'package:app/core/di/modules/bid_project_dependencies.dart';
import 'package:app/core/di/modules/category_config_dependencies.dart';
import 'package:app/core/di/modules/estimate_dependencies.dart';
import 'package:app/core/di/modules/inspiration_dependencies.dart';
import 'package:app/core/di/modules/messaging_dependencies.dart';
import 'package:app/core/di/modules/notification_dependencies.dart';
import 'package:app/core/di/modules/past_projects_dependencies.dart';
import 'package:app/core/di/modules/profile_dependencies.dart';
import 'package:app/core/di/modules/shell_dependencies.dart';
// Deferred for future release: fabricator story dependency registration is temporarily disabled.
// import 'package:app/core/di/modules/story_dependencies.dart';
import 'package:app/core/di/modules/subscription_dependencies.dart';
import 'package:get_it/get_it.dart';

void registerFeatureModules(GetIt getIt) {
  registerAuthDependencies(getIt);
  registerShellDependencies(getIt);
  // Deferred for future release: fabricator story dependency registration is temporarily disabled.
  // registerStoryDependencies(getIt);
  registerProfileDependencies(getIt);
  registerNotificationDependencies(getIt);
  registerPastProjectsDependencies(getIt);
  registerBidProjectDependencies(getIt);
  registerMessagingDependencies(getIt);
  registerInspirationDependencies(getIt);
  registerEstimateDependencies(getIt);
  registerCategoryConfigDependencies(getIt);
  registerSubscriptionDependencies(getIt);
}
