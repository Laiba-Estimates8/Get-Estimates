import 'dart:async';

import 'package:app/features/subscription/domain/repositories/architect_subscription_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ArchitectSubscriptionState {
  const ArchitectSubscriptionState({
    this.loading = true,
    this.subscription,
    this.error = '',
  });

  final bool loading;
  final Map<String, dynamic>? subscription;
  final String error;
}

class ArchitectSubscriptionCubit extends Cubit<ArchitectSubscriptionState> {
  ArchitectSubscriptionCubit(this._repository)
    : super(const ArchitectSubscriptionState());

  final ArchitectSubscriptionRepository _repository;
  StreamSubscription<Map<String, dynamic>?>? _subscription;

  void start() {
    _subscription?.cancel();
    _subscription = _repository.watchCurrentSubscription().listen(
      (value) =>
          emit(ArchitectSubscriptionState(loading: false, subscription: value)),
      onError: (error, stackTrace) => emit(
        const ArchitectSubscriptionState(
          loading: false,
          error: 'Could not load your Architect subscription.',
        ),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
