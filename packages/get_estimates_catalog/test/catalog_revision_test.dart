import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:get_estimates_catalog/get_estimates_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'remote revisions remain different until their own fetch is applied',
    () async {
      var value = Timestamp(100, 1);
      var offline = false;
      final revision = CatalogRevision(
        readTimestamp: () async {
          if (offline) throw StateError('offline');
          return value;
        },
      );
      final beforeFetch = await revision.read();
      value = Timestamp(100, 2);
      await revision.markApplied(beforeFetch);
      expect(await revision.hasUnappliedRevision(), true);
      await revision.markApplied(await revision.read());
      expect(await revision.hasUnappliedRevision(), false);
      offline = true;
      expect(await revision.read(), isNull);
      expect(await revision.isApplied('100:2'), true);
    },
  );
  test('freshness uses persisted server revision, never phone time', () async {
    final revision = CatalogRevision();
    final serverBefore = CatalogRevision.token(Timestamp(100, 1))!;
    final serverAfter = CatalogRevision.token(Timestamp(100, 2))!;
    await revision.markApplied(serverBefore);
    expect(await CatalogRevision().isApplied(serverBefore), true);
    expect(await revision.isApplied(serverAfter), false);
    await revision.markApplied(serverAfter);
    expect(await revision.isApplied(serverAfter), true);
    expect(await revision.isApplied(serverBefore), false);
  });
  test(
    'unknown fetch revision cannot acknowledge a later publication',
    () async {
      final revision = CatalogRevision();
      await revision.markApplied('100:1');
      await revision.markApplied(null);
      expect(await revision.isApplied('100:1'), false);
      expect(await revision.isApplied('100:2'), false);
    },
  );
}
