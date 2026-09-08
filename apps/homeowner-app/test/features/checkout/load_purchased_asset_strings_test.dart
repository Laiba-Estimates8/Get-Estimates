import 'dart:async';
import 'package:app/features/checkout/domain/usecases/load_purchased_asset_strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rejects a requested owner different from the signed-in user', () async {
    var loaded = false;
    await expectLater(
      loadPurchasedAssetStrings(
        requestedUid: 'alice',
        currentUid: () => 'bob',
        load: (_) async {
          loaded = true;
          return [];
        },
      ),
      throwsStateError,
    );
    expect(loaded, false);
  });
  test(
    'discards a response when the account switches during the fetch',
    () async {
      var user = 'alice';
      final response = Completer<List<String>>();
      final result = loadPurchasedAssetStrings(
        requestedUid: user,
        currentUid: () => user,
        load: (_) => response.future,
      );
      final rejected = expectLater(result, throwsStateError);
      user = 'bob';
      response.complete(['alice-purchase']);
      await rejected;
    },
  );
  test('returns immutable results only for the current owner', () async {
    final result = await loadPurchasedAssetStrings(
      requestedUid: 'alice',
      currentUid: () => 'alice',
      load: (uid) async => ['$uid-purchase'],
    );
    expect(result, ['alice-purchase']);
    expect(() => result.add('forged'), throwsUnsupportedError);
  });
}
