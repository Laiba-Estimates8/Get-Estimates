import 'package:flutter_bloc/flutter_bloc.dart';
import '../../application/usecases/load_carousel_product_usecase.dart';
import '../../domain/entities/carousel_product.dart';

class CarouselProductState {
  const CarouselProductState({
    this.product,
    this.loading = false,
    this.failed = false,
  });
  final CarouselProduct? product;
  final bool loading;
  final bool failed;
}

class CarouselProductCubit extends Cubit<CarouselProductState> {
  CarouselProductCubit(this._load) : super(const CarouselProductState());
  final LoadCarouselProductUseCase _load;
  int _generation = 0;
  Future<void> load(String feedId) async {
    final generation = ++_generation;
    emit(const CarouselProductState(loading: true));
    try {
      final product = await _load(feedId);
      if (!isClosed && generation == _generation) {
        emit(CarouselProductState(product: product));
      }
    } catch (_) {
      if (!isClosed && generation == _generation) {
        emit(const CarouselProductState(failed: true));
      }
    }
  }
}
