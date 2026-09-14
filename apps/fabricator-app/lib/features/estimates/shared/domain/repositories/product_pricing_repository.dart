abstract interface class ProductPricingRepository {
  Stream<double?> watchRate(String productId, {String? pillarLabel});
}

class WatchProductPriceUseCase {
  const WatchProductPriceUseCase(this._repository);
  final ProductPricingRepository _repository;
  Stream<double?> call(String productId, {String? pillarLabel}) =>
      _repository.watchRate(productId, pillarLabel: pillarLabel);
}
