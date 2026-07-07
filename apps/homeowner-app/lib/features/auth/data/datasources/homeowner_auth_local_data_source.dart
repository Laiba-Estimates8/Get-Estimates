import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/shared/models/homeowner_auth_access.dart';

class HomeownerAuthLocalDataSource {
  const HomeownerAuthLocalDataSource._();

  static const HomeownerAuthLocalDataSource instance =
      HomeownerAuthLocalDataSource._();

  Future<void> savePendingHomeownerAuthIntent(HomeownerAuthIntent intent) {
    return LocalStorageService.instance.savePendingHomeownerAuthIntent(intent);
  }

  Future<void> clearPendingHomeownerAuthIntent() {
    return LocalStorageService.instance.clearPendingHomeownerAuthIntent();
  }

  HomeownerAuthIntent? getPendingHomeownerAuthIntent() {
    return LocalStorageService.instance.getPendingHomeownerAuthIntent();
  }

  PendingPhoneAuthSession? getPendingPhoneAuth() {
    return LocalStorageService.instance.getPendingPhoneAuth();
  }

  Future<void> savePendingPhoneAuth({
    required String phoneNumber,
    required String flow,
    required String fullName,
    required String city,
    bool allowProfileCompletion = false,
    String channel = 'phone',
    String? sessionId,
    int cooldownSeconds = 60,
    int resendAttempt = 0,
    bool phoneFallbackUnlocked = false,
  }) {
    return LocalStorageService.instance.savePendingPhoneAuth(
      phoneNumber: phoneNumber,
      flow: flow,
      fullName: fullName,
      city: city,
      allowProfileCompletion: allowProfileCompletion,
      channel: channel,
      sessionId: sessionId,
      cooldownSeconds: cooldownSeconds,
      resendAttempt: resendAttempt,
      phoneFallbackUnlocked: phoneFallbackUnlocked,
    );
  }

  Future<void> updatePendingPhoneAuthHybridState({
    String? channel,
    String? sessionId,
    int? cooldownSeconds,
    int? resendAttempt,
    bool? phoneFallbackUnlocked,
    String? verificationId,
  }) {
    return LocalStorageService.instance.updatePendingPhoneAuthHybridState(
      channel: channel,
      sessionId: sessionId,
      cooldownSeconds: cooldownSeconds,
      resendAttempt: resendAttempt,
      phoneFallbackUnlocked: phoneFallbackUnlocked,
      verificationId: verificationId,
    );
  }

  Future<void> clearPendingPhoneAuth() {
    return LocalStorageService.instance.clearPendingPhoneAuth();
  }

  Future<void> setIsLoggedIn(bool value) {
    return LocalStorageService.instance.setIsLoggedIn(value);
  }
}
