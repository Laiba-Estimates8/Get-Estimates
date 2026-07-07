import 'package:app/features/checkout/domain/repositories/checkout_order_repository.dart';
import 'package:app/features/checkout/domain/entities/checkout_cart_item.dart';
import 'package:app/features/checkout/data/stores/cart_store.dart';
import 'package:app/features/checkout/data/stores/user_purchased_assets_store.dart';
import 'package:app/features/checkout/domain/support/architecture_payment_terms.dart';

class CheckoutOrderRepositoryImpl implements CheckoutOrderRepository {
  CheckoutOrderRepositoryImpl(this._purchasedAssetsStore, this._cartStore);

  final PurchasedAssetsStore _purchasedAssetsStore;
  final CartStore _cartStore;

  @override
  Future<void> completeCheckoutItems(
    Iterable<CartItem> items, {
    ArchitecturePaymentTerm? architectureTermPaid,
    bool clearCart = true,
  }) async {
    await _purchasedAssetsStore.addFromCheckoutItems(
      items,
      architectureTermPaid: architectureTermPaid,
    );
    if (clearCart) {
      _cartStore.clear();
    }
  }
}
