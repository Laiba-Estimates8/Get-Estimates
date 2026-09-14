import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/product_pricing_repository.dart';

class ProductPricingCubit extends Cubit<double?> {
  ProductPricingCubit(this._watchPrice) : super(null);
  final WatchProductPriceUseCase _watchPrice;
  StreamSubscription<double?>? _subscription;
  int _generation = 0;

  Future<void> load(String productId, {String? pillarLabel}) async {
    final generation = ++_generation;
    await _subscription?.cancel();
    if (isClosed || generation != _generation) return;
    emit(null);
    _subscription = _watchPrice(productId, pillarLabel: pillarLabel).listen(
      (rate) {
        if (!isClosed && generation == _generation) emit(rate);
      },
      onError: (Object _) {
        if (!isClosed && generation == _generation) emit(null);
      },
    );
  }

  @override
  Future<void> close() async {
    _generation++;
    await _subscription?.cancel();
    return super.close();
  }
}
