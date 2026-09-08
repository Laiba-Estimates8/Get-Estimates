import '../entities/product_share.dart';

class ShareProductUseCase {
  const ShareProductUseCase(this.repository);
  final ProductShareRepository repository;
  Future<List<ProductShareChat>> loadChats() => repository.loadChats();
  Future<void> send(ProductShareChat chat, SharedProduct product) =>
      repository.send(chat, product);
}
