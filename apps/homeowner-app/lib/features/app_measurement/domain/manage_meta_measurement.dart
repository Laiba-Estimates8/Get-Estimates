import 'meta_measurement_repository.dart';

class ManageMetaMeasurement {
  ManageMetaMeasurement(this._repository);
  final MetaMeasurementRepository _repository;
  bool get configured => _repository.configured;
  Future<bool?> readConsent() => _repository.readConsent();
  Future<void> choose(bool allowed) => _repository.setConsent(allowed);
  Future<void> appOpened() => _repository.activate();
}
