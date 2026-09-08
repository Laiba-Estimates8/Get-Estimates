import 'package:app/features/subscription/domain/entities/store_subscription_product.dart';

abstract class FabricatorStoreBillingRepository {
  Future<List<StoreSubscriptionProduct>> loadProducts(Set<String> productIds);

  Stream<StorePurchaseEvent> watchPurchases();

  Future<void> purchase(String productId);

  Future<void> restorePurchases();

  Future<void> dispose();
}
