import 'package:app/features/checkout/domain/entities/checkout_cart_item.dart';
import 'package:app/features/checkout/domain/repositories/checkout_order_repository.dart';
import 'package:app/features/checkout/domain/support/architecture_payment_terms.dart';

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
