class CheckoutPaymentCard {
  const CheckoutPaymentCard({
    required this.nameOnCard,
    required this.cardNumber,
    required this.expiry,
    required this.cvc,
  });

  final String nameOnCard;
  final String cardNumber;
  final String expiry;
  final String cvc;
}
