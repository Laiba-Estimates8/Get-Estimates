import 'package:app/features/checkout/domain/entities/checkout_payment_card.dart';
import 'package:app/features/checkout/domain/repositories/checkout_payment_card_repository.dart';

class SaveCheckoutPaymentCardUseCase {
  SaveCheckoutPaymentCardUseCase(this._repository);

  final CheckoutPaymentCardRepository _repository;

  Future<void> call(CheckoutPaymentCard card) => _repository.save(card);
}
