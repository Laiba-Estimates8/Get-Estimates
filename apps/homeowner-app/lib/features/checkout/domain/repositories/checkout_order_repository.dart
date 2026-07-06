import 'package:app/core/home_owner/architecture_payment_terms.dart';
import 'package:app/core/home_owner/cart_store.dart';

abstract class CheckoutOrderRepository {
  Future<void> completeCheckoutItems(
    Iterable<CartItem> items, {
    ArchitecturePaymentTerm? architectureTermPaid,
    bool clearCart = true,
  });
}
