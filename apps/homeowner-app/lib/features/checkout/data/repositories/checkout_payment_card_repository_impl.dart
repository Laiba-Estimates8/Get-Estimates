import 'package:app/features/checkout/data/stores/saved_payment_card_store.dart';
import 'package:app/features/checkout/domain/entities/checkout_payment_card.dart';
import 'package:app/features/checkout/domain/repositories/checkout_payment_card_repository.dart';

class CheckoutPaymentCardRepositoryImpl
    implements CheckoutPaymentCardRepository {
  CheckoutPaymentCardRepositoryImpl(this._store);

  final SavedPaymentCardStore _store;

  @override
  Future<void> delete() => _store.delete();

  @override
  CheckoutPaymentCard? get savedCard {
    final card = _store.savedCard;
    if (card == null) return null;
    return CheckoutPaymentCard(
      nameOnCard: card.nameOnCard,
      cardNumber: card.cardNumber,
      expiry: card.expiry,
      cvc: card.cvc,
    );
  }

  @override
  Future<void> save(CheckoutPaymentCard card) {
    return _store.save(
      SavedPaymentCard(
        nameOnCard: card.nameOnCard,
        cardNumber: card.cardNumber,
        expiry: card.expiry,
        cvc: card.cvc,
      ),
    );
  }
}
