import 'dart:async';

import 'package:app/features/subscription/domain/entities/store_subscription_product.dart';
import 'package:app/features/subscription/domain/repositories/fabricator_store_billing_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FabricatorStoreBillingState {
  const FabricatorStoreBillingState({
    this.loading = false,
    this.purchasePending = false,
    this.products = const <String, StoreSubscriptionProduct>{},
    this.message,
  });

  final bool loading;
  final bool purchasePending;
  final Map<String, StoreSubscriptionProduct> products;
  final String? message;

  FabricatorStoreBillingState copyWith({
    bool? loading,
    bool? purchasePending,
    Map<String, StoreSubscriptionProduct>? products,
    String? message,
    bool clearMessage = false,
  }) => FabricatorStoreBillingState(
    loading: loading ?? this.loading,
    purchasePending: purchasePending ?? this.purchasePending,
    products: products ?? this.products,
    message: clearMessage ? null : (message ?? this.message),
  );
}

class FabricatorStoreBillingCubit extends Cubit<FabricatorStoreBillingState> {
  FabricatorStoreBillingCubit(this._repository)
    : super(const FabricatorStoreBillingState()) {
    _purchaseSubscription = _repository.watchPurchases().listen(
      _onPurchaseEvent,
    );
  }

  final FabricatorStoreBillingRepository _repository;
  late final StreamSubscription<StorePurchaseEvent> _purchaseSubscription;
  Set<String> _loadedIds = const <String>{};

  Future<void> load(Set<String> productIds) async {
    if (productIds.isEmpty ||
        _loadedIds.length == productIds.length &&
            _loadedIds.containsAll(productIds)) {
      return;
    }
    emit(state.copyWith(loading: true, clearMessage: true));
    try {
      final products = await _repository.loadProducts(productIds);
      _loadedIds = Set<String>.from(productIds);
      emit(
        state.copyWith(
          loading: false,
          products: <String, StoreSubscriptionProduct>{
            for (final product in products) product.id: product,
          },
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          loading: false,
          message:
              'Subscriptions are not configured for this store account yet.',
        ),
      );
    }
  }

  Future<void> purchase(String productId) async {
    emit(state.copyWith(purchasePending: true, clearMessage: true));
    try {
      await _repository.purchase(productId);
    } catch (error) {
      emit(
        state.copyWith(
          purchasePending: false,
          message: error is StateError
              ? error.message
              : 'The purchase could not be started.',
        ),
      );
    }
  }

  Future<void> restore() async {
    emit(state.copyWith(purchasePending: true, clearMessage: true));
    try {
      await _repository.restorePurchases();
      emit(
        state.copyWith(
          purchasePending: false,
          message: 'Restore check completed.',
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          purchasePending: false,
          message: 'Purchases could not be restored. Try again.',
        ),
      );
    }
  }

  void _onPurchaseEvent(StorePurchaseEvent event) {
    switch (event.state) {
      case StorePurchaseState.pending:
        emit(state.copyWith(purchasePending: true, clearMessage: true));
      case StorePurchaseState.verified:
        emit(
          state.copyWith(
            purchasePending: false,
            message: 'Subscription verified. Your access is now active.',
          ),
        );
      case StorePurchaseState.canceled:
        emit(state.copyWith(purchasePending: false, clearMessage: true));
      case StorePurchaseState.failed:
        emit(
          state.copyWith(
            purchasePending: false,
            message: event.message ?? 'The purchase could not be verified.',
          ),
        );
    }
  }

  @override
  Future<void> close() async {
    await _purchaseSubscription.cancel();
    await _repository.dispose();
    return super.close();
  }
}
