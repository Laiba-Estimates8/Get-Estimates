import 'package:app/features/checkout/data/stores/cart_store.dart';
import 'package:app/features/checkout/presentation/pages/homeowner_checkout_payment_proof_page.dart'
    as feature;
import 'package:flutter/widgets.dart';

class HomeOwnerCheckoutPaymentProofPage extends StatelessWidget {
  const HomeOwnerCheckoutPaymentProofPage({
    super.key,
    required this.totalFormatted,
    required this.itemCount,
    this.cartProductIds = const [],
    this.cartItems = const [],
    this.architecturePaymentTermIndex,
  });

  factory HomeOwnerCheckoutPaymentProofPage.fromRouteArgs(
    Map<String, dynamic> args,
  ) {
    final page = feature.HomeOwnerCheckoutPaymentProofPage.fromRouteArgs(args);
    return HomeOwnerCheckoutPaymentProofPage(
      totalFormatted: page.totalFormatted,
      itemCount: page.itemCount,
      cartProductIds: page.cartProductIds,
      cartItems: page.cartItems,
      architecturePaymentTermIndex: page.architecturePaymentTermIndex,
    );
  }

  final String totalFormatted;
  final int itemCount;
  final List<String> cartProductIds;
  final List<CartItem> cartItems;
  final int? architecturePaymentTermIndex;

  @override
  Widget build(BuildContext context) =>
      feature.HomeOwnerCheckoutPaymentProofPage(
        totalFormatted: totalFormatted,
        itemCount: itemCount,
        cartProductIds: cartProductIds,
        cartItems: cartItems,
        architecturePaymentTermIndex: architecturePaymentTermIndex,
      );
}
