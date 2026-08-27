import 'dart:async';

import 'package:app/features/subscription/domain/repositories/architect_subscription_repository.dart';
import 'package:app/features/subscription/presentation/cubit/architect_subscription_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeArchitectSubscriptionRepository
    implements ArchitectSubscriptionRepository {
  final controller = StreamController<Map<String, dynamic>?>();

  @override
  Stream<Map<String, dynamic>?> watchCurrentSubscription() => controller.stream;
}

void main() {
  test('shows an Architect subscription from the dedicated contract', () async {
    final repository = _FakeArchitectSubscriptionRepository();
    final cubit = ArchitectSubscriptionCubit(repository)..start();
    repository.controller.add(const {'status': 'active'});
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.subscription?['status'], 'active');

    await cubit.close();
    await repository.controller.close();
  });

  test('shows not enrolled when no subscription record exists', () async {
    final repository = _FakeArchitectSubscriptionRepository();
    final cubit = ArchitectSubscriptionCubit(repository)..start();
    repository.controller.add(null);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.loading, isFalse);
    expect(cubit.state.subscription, isNull);

    await cubit.close();
    await repository.controller.close();
  });
}
