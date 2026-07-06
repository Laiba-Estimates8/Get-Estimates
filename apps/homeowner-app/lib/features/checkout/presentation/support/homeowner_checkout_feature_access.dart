import 'package:app/core/home_owner/cart_store.dart';
import 'package:app/core/home_owner/saved_payment_card_store.dart';
import 'package:app/core/home_owner/user_purchased_assets_store.dart';
import 'package:app/features/checkout/application/usecases/complete_checkout_order_usecase.dart';
import 'package:app/features/checkout/application/usecases/delete_checkout_payment_card_usecase.dart';
import 'package:app/features/checkout/application/usecases/save_checkout_payment_card_usecase.dart';
import 'package:app/features/checkout/data/repositories/checkout_order_repository_impl.dart';
import 'package:app/features/checkout/data/repositories/checkout_payment_card_repository_impl.dart';

class HomeownerCheckoutFeatureAccess {
  HomeownerCheckoutFeatureAccess._();

  static final CheckoutPaymentCardRepositoryImpl _paymentCardRepository =
      CheckoutPaymentCardRepositoryImpl(SavedPaymentCardStore.instance);
  static final CheckoutOrderRepositoryImpl _orderRepository =
      CheckoutOrderRepositoryImpl(
        PurchasedAssetsStore.instance,
        CartStore.instance,
      );

  static final SaveCheckoutPaymentCardUseCase savePaymentCard =
      SaveCheckoutPaymentCardUseCase(_paymentCardRepository);
  static final DeleteCheckoutPaymentCardUseCase deletePaymentCard =
      DeleteCheckoutPaymentCardUseCase(_paymentCardRepository);
  static final CompleteCheckoutOrderUseCase completeCheckoutOrder =
      CompleteCheckoutOrderUseCase(_orderRepository);
}
