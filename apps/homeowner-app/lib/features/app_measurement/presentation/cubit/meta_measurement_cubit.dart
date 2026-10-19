import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/manage_meta_measurement.dart';

class MetaMeasurementCubit extends Cubit<bool?> {
  MetaMeasurementCubit(this._manage) : super(null);
  final ManageMetaMeasurement _manage;
  bool get configured => _manage.configured;

  Future<void> load() async {
    if (!configured) return;
    emit(await _manage.readConsent());
  }

  Future<bool> choose(bool allowed) async {
    try {
      await _manage.choose(allowed);
      emit(allowed);
      return true;
    } catch (_) {
      // Advertising measurement must never prevent normal app use.
      emit(await _manage.readConsent());
      return false;
    }
  }

  Future<void> appOpened() async {
    if (!configured) return;
    try {
      await _manage.appOpened();
    } catch (_) {
      // A missing platform service/network must not affect app startup.
    }
  }
}
