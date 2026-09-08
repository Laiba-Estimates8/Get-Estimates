import 'dart:async';

import 'package:app/features/subscription/domain/entities/store_subscription_product.dart';
import 'package:app/features/subscription/domain/repositories/fabricator_store_billing_repository.dart';
import 'package:app/features/subscription/presentation/cubit/fabricator_store_billing_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStoreBillingRepository implements FabricatorStoreBillingRepository {
  final events = StreamController<StorePurchaseEvent>();
  var loadCalls = 0;
  var restoreCalls = 0;
  var failNextLoad = false;

  @override
  Future<List<StoreSubscriptionProduct>> loadProducts(
    Set<String> productIds,
  ) async {
    loadCalls += 1;
    if (failNextLoad) {
      failNextLoad = false;
      throw StateError('offline');
    }
    return productIds
        .map(
          (id) => StoreSubscriptionProduct(
            id: id,
            title: 'Gold',
            description: 'Gold plan',
            localizedPrice: 'PKR 1,000',
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> purchase(String productId) async {}

  @override
  Future<void> restorePurchases() async {
    restoreCalls += 1;
  }

  @override
  Stream<StorePurchaseEvent> watchPurchases() => events.stream;

  @override
  Future<void> dispose() => events.close();
}

void main() {
  test('retries the same catalog after a temporary load failure', () async {
    final repository = _FakeStoreBillingRepository()..failNextLoad = true;
    final cubit = FabricatorStoreBillingCubit(repository);
    const productId = 'getestimates_fabricator_gold_monthly';

    await cubit.load(const {productId});
    expect(cubit.state.message, contains('not configured'));

    await cubit.load(const {productId});
    expect(repository.loadCalls, 2);
    expect(cubit.state.products, contains(productId));

    await cubit.close();
  });

  test('clears restore progress when the store has nothing to emit', () async {
    final repository = _FakeStoreBillingRepository();
    final cubit = FabricatorStoreBillingCubit(repository);

    await cubit.restore();

    expect(repository.restoreCalls, 1);
    expect(cubit.state.purchasePending, isFalse);
    expect(cubit.state.message, 'Restore check completed.');

    await cubit.close();
  });

  test('verified purchase event activates success feedback', () async {
    final repository = _FakeStoreBillingRepository();
    final cubit = FabricatorStoreBillingCubit(repository);

    repository.events.add(
      const StorePurchaseEvent(
        productId: 'getestimates_fabricator_gold_monthly',
        state: StorePurchaseState.verified,
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.purchasePending, isFalse);
    expect(cubit.state.message, contains('Subscription verified'));

    await cubit.close();
  });
}
