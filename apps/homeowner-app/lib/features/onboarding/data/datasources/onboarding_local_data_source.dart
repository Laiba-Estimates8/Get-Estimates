import 'package:app/core/storage/local_storage_service.dart';

class OnboardingLocalDataSource {
  const OnboardingLocalDataSource._();

  static const OnboardingLocalDataSource instance =
      OnboardingLocalDataSource._();

  Future<void> setHasSeenOnboarding(bool value) {
    return LocalStorageService.instance.setHasSeenOnboarding(value);
  }
}
