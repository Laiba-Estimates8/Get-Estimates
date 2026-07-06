import 'package:app/features/checkout/data/stores/cart_store.dart';
import 'package:app/features/checkout/domain/support/architecture_payment_terms.dart';

abstract class CheckoutOrderRepository {
  Future<void> completeCheckoutItems(
    Iterable<CartItem> items, {
    ArchitecturePaymentTerm? architectureTermPaid,
    bool clearCart = true,
  });
}
