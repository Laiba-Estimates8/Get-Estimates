import 'package:app/core/home_owner/architecture_payment_terms.dart';
import 'package:app/core/home_owner/cart_store.dart';
import 'package:app/core/home_owner/user_purchased_assets_store.dart';
import 'package:app/features/checkout/domain/repositories/checkout_order_repository.dart';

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
