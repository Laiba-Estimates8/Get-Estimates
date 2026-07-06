import 'package:app/features/checkout/domain/repositories/checkout_payment_card_repository.dart';

class DeleteCheckoutPaymentCardUseCase {
  DeleteCheckoutPaymentCardUseCase(this._repository);

  final CheckoutPaymentCardRepository _repository;

  Future<void> call() => _repository.delete();
}
