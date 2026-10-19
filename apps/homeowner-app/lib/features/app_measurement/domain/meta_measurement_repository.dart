abstract interface class MetaMeasurementRepository {
  bool get configured;
  Future<bool?> readConsent();
  Future<void> setConsent(bool allowed);
  Future<void> activate({bool requestTrackingPermission = false});
}
