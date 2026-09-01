import 'package:error_monitoring_sdk/src/storage/local_queue.dart';
import 'package:error_monitoring_sdk/src/storage/queue_cipher.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('migrates legacy queue rows to encrypted payloads', () async {
    final databasePath = path.join(
      await getDatabasesPath(),
      'error_monitoring.db',
    );
    await deleteDatabase(databasePath);

    final legacy = await openDatabase(
      databasePath,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE error_queue (
            id TEXT PRIMARY KEY,
            message TEXT NOT NULL,
            severity TEXT NOT NULL,
            errorType TEXT NOT NULL,
            stackTrace TEXT,
            timestamp TEXT NOT NULL,
            userId TEXT,
            customData TEXT,
            context TEXT,
            isSynced INTEGER DEFAULT 0,
            createdAt TEXT NOT NULL
          )
        ''');
      },
    );
    await legacy.insert('error_queue', {
      'id': 'legacy-event',
      'message': 'legacy redacted message',
      'severity': 'high',
      'errorType': 'LegacyError',
      'stackTrace': 'stack',
      'timestamp': '2026-09-01T12:00:00.000Z',
      'userId': 'sha256:test',
      'customData': '{"screen":"home"}',
      'context': '{"appVersion":"1.0.0"}',
      'isSynced': 0,
      'createdAt': '2026-09-01T12:00:00.000Z',
    });
    await legacy.close();

    final cipher = QueueCipher.forTesting(
      List<int>.generate(32, (index) => index),
    );
    final queue = LocalQueue(appName: 'MigrationTest', cipher: cipher);
    await queue.init();

    final migratedEvents = await queue.getPendingErrors();
    expect(migratedEvents, hasLength(1));
    expect(migratedEvents.single.message, 'legacy redacted message');
    await queue.close();

    final migratedDb = await openDatabase(databasePath, version: 2);
    final rows = await migratedDb.query('error_queue');
    expect(rows.single.keys, contains('payload'));
    expect(rows.single['payload'], isNot(contains('legacy redacted message')));
    expect(rows.single.keys, isNot(contains('message')));
    await migratedDb.close();
    await deleteDatabase(databasePath);
  });
}
