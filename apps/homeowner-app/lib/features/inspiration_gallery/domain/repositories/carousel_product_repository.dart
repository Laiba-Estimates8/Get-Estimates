import '../entities/carousel_product.dart';

abstract class CarouselProductRepository {
  Future<CarouselProduct> load(String feedId);
}
