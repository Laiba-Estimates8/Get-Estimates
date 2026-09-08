import 'dart:async';
import 'dart:io';

import 'package:app/features/subscription/domain/entities/store_subscription_product.dart';
import 'package:app/features/subscription/domain/repositories/fabricator_store_billing_repository.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class FabricatorStoreBillingRepositoryImpl
    implements FabricatorStoreBillingRepository {
  FabricatorStoreBillingRepositoryImpl(this._purchase, this._functions);

  final InAppPurchase _purchase;
  final FirebaseFunctions _functions;
  final Map<String, ProductDetails> _products = <String, ProductDetails>{};
  final StreamController<StorePurchaseEvent> _events =
      StreamController<StorePurchaseEvent>.broadcast();
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  @override
  Future<List<StoreSubscriptionProduct>> loadProducts(
    Set<String> productIds,
  ) async {
    if (!await _purchase.isAvailable()) {
      throw StateError('Subscriptions are unavailable on this device.');
    }
    _subscription ??= _purchase.purchaseStream.listen(
      _handlePurchases,
      onError: (Object error) => _events.add(
        const StorePurchaseEvent(
          productId: '',
          state: StorePurchaseState.failed,
          message: 'The store connection was interrupted. Try again.',
        ),
      ),
    );
    final response = await _purchase.queryProductDetails(productIds);
    if (response.error != null) {
      throw StateError('Subscription products could not be loaded.');
    }
    _products
      ..clear()
      ..addEntries(response.productDetails.map((p) => MapEntry(p.id, p)));
    return response.productDetails
        .map(
          (product) => StoreSubscriptionProduct(
            id: product.id,
            title: product.title,
            description: product.description,
            localizedPrice: product.price,
          ),
        )
        .toList(growable: false);
  }

  @override
  Stream<StorePurchaseEvent> watchPurchases() => _events.stream;

  @override
  Future<void> purchase(String productId) async {
    final product = _products[productId];
    if (product == null) {
      throw StateError('This subscription is not configured in the store.');
    }
    final started = await _purchase.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
    if (!started) {
      throw StateError('The store could not start this purchase.');
    }
  }

  Future<void> _handlePurchases(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.pending) {
        _events.add(
          StorePurchaseEvent(
            productId: purchase.productID,
            state: StorePurchaseState.pending,
          ),
        );
        continue;
      }
      if (purchase.status == PurchaseStatus.canceled) {
        _events.add(
          StorePurchaseEvent(
            productId: purchase.productID,
            state: StorePurchaseState.canceled,
          ),
        );
        continue;
      }
      if (purchase.status == PurchaseStatus.error) {
        _events.add(
          StorePurchaseEvent(
            productId: purchase.productID,
            state: StorePurchaseState.failed,
            message: 'The purchase was not completed. Try again.',
          ),
        );
        continue;
      }
      if (purchase.status != PurchaseStatus.purchased &&
          purchase.status != PurchaseStatus.restored) {
        continue;
      }

      try {
        final callable = _functions.httpsCallable(
          'verifyFabricatorStoreSubscription',
        );
        await callable.call<Map<String, dynamic>>(<String, dynamic>{
          'platform': Platform.isIOS ? 'ios' : 'android',
          'productId': purchase.productID,
          'purchaseId': purchase.purchaseID,
          'verificationData': purchase.verificationData.serverVerificationData,
          'verificationSource': purchase.verificationData.source,
        });
        if (purchase.pendingCompletePurchase) {
          await _purchase.completePurchase(purchase);
        }
        _events.add(
          StorePurchaseEvent(
            productId: purchase.productID,
            state: StorePurchaseState.verified,
          ),
        );
      } catch (_) {
        _events.add(
          StorePurchaseEvent(
            productId: purchase.productID,
            state: StorePurchaseState.failed,
            message:
                'The store receipt could not be verified. No access was granted.',
          ),
        );
      }
    }
  }

  @override
  Future<void> restorePurchases() => _purchase.restorePurchases();

  @override
  Future<void> dispose() async {
    await _subscription?.cancel();
    await _events.close();
  }
}
