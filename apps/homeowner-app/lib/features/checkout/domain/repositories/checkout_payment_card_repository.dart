import 'package:app/features/checkout/domain/entities/checkout_payment_card.dart';

abstract class CheckoutPaymentCardRepository {
  CheckoutPaymentCard? get savedCard;

  Future<void> save(CheckoutPaymentCard card);

  Future<void> delete();
}
