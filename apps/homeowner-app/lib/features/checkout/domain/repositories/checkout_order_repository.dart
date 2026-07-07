import 'package:app/features/checkout/domain/entities/checkout_cart_item.dart';
import 'package:app/features/checkout/domain/support/architecture_payment_terms.dart';

abstract class CheckoutOrderRepository {
  Future<void> completeCheckoutItems(
    Iterable<CartItem> items, {
    ArchitecturePaymentTerm? architectureTermPaid,
    bool clearCart = true,
  });
}
