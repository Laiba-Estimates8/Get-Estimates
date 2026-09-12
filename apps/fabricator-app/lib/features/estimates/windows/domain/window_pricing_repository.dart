import 'package:get_estimates_pricing/get_estimates_pricing.dart';

abstract interface class WindowPricingRepository {
  Stream<MaterialPricingDoc> watch();
}

class WatchWindowPricingUseCase {
  const WatchWindowPricingUseCase(this._repository);
  final WindowPricingRepository _repository;
  Stream<MaterialPricingDoc> call() => _repository.watch();
}
