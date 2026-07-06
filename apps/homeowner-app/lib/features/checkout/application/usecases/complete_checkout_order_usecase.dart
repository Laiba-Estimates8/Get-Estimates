import 'package:app/core/home_owner/architecture_payment_terms.dart';
import 'package:app/core/home_owner/cart_store.dart';
import 'package:app/features/checkout/domain/repositories/checkout_order_repository.dart';

class CompleteCheckoutOrderUseCase {
  CompleteCheckoutOrderUseCase(this._repository);

  final CheckoutOrderRepository _repository;

  Future<void> call(
    Iterable<CartItem> items, {
    ArchitecturePaymentTerm? architectureTermPaid,
    bool clearCart = true,
  }) {
    return _repository.completeCheckoutItems(
      items,
      architectureTermPaid: architectureTermPaid,
      clearCart: clearCart,
    );
  }
}
