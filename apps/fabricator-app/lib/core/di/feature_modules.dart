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
import 'package:app/core/di/modules/story_dependencies.dart';
import 'package:app/core/di/modules/subscription_dependencies.dart';
import 'package:get_it/get_it.dart';
import 'modules/designer_workspace_dependencies.dart';

void registerFeatureModules(GetIt getIt) {
  registerAuthDependencies(getIt);
  registerShellDependencies(getIt);
  registerStoryDependencies(getIt);
  registerProfileDependencies(getIt);
  registerNotificationDependencies(getIt);
  registerPastProjectsDependencies(getIt);
  registerBidProjectDependencies(getIt);
  registerMessagingDependencies(getIt);
  registerInspirationDependencies(getIt);
  registerEstimateDependencies(getIt);
  registerCategoryConfigDependencies(getIt);
  registerSubscriptionDependencies(getIt);
  registerDesignerWorkspaceDependencies(getIt);
}
