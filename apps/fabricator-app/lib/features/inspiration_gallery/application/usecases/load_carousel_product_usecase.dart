import '../../domain/entities/carousel_product.dart';
import '../../domain/repositories/carousel_product_repository.dart';

class LoadCarouselProductUseCase {
  const LoadCarouselProductUseCase(this.repository);
  final CarouselProductRepository repository;
  Future<CarouselProduct> call(String feedId) => repository.load(feedId);
}
