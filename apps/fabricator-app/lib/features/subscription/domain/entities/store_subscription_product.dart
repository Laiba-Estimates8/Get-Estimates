class StoreSubscriptionProduct {
  const StoreSubscriptionProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.localizedPrice,
  });

  final String id;
  final String title;
  final String description;
  final String localizedPrice;
}

enum StorePurchaseState { pending, verified, canceled, failed }

class StorePurchaseEvent {
  const StorePurchaseEvent({
    required this.productId,
    required this.state,
    this.message,
  });

  final String productId;
  final StorePurchaseState state;
  final String? message;
}
