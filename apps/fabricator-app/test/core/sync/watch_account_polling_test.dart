import 'dart:async';
import 'package:app/core/sync/watch_account_polling.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> until(bool Function() condition) async {
  for (var attempt = 0; attempt < 200; attempt++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail('Expected polling event was not received');
}

void main() {
  test('refreshes new listings and recovers after a failed request', () async {
    final accounts = StreamController<String?>();
    var calls = 0;
    final values = <int>[];
    final errors = <Object>[];
    final subscription = watchAccountPolling(
      accounts: accounts.stream,
      empty: 0,
      interval: const Duration(milliseconds: 20),
      fetch: (_) async {
        calls++;
        if (calls == 2) throw StateError('offline');
        return calls;
      },
    ).listen(values.add, onError: errors.add);
    accounts.add('owner');
    await until(() => values.isNotEmpty);
    expect(values.first, 1);
    await until(() => errors.isNotEmpty);
    expect(errors, hasLength(1));
    await until(() => values.contains(3));
    expect(values.take(2), [1, 3]);
    await subscription.cancel();
    final stoppedCalls = calls;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(calls, stoppedCalls);
    await accounts.close();
  });

  test('switching accounts discards an in-flight response', () async {
    final accounts = StreamController<String?>();
    final pending = Completer<String>();
    final values = <String>[];
    final subscription = watchAccountPolling(
      accounts: accounts.stream,
      empty: '',
      fetch: (uid) => uid == 'first' ? pending.future : Future.value(uid),
    ).listen(values.add);
    accounts.add('first');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    accounts.add('second');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    pending.complete('private first account data');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(values, ['', 'second']);
    accounts.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(values.last, '');
    await subscription.cancel();
    await accounts.close();
  });
}
