import 'dart:io';

import 'package:app/core/persistence/database/database_tables.dart';
import 'package:app/core/persistence/database/migrations/migration_v1.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    HomeownerSavedEstimateRecords,
    HomeownerSavedDesignRecords,
    HomeownerPurchasedAssetRecords,
    HomeownerEstimateDraftRecords,
    HomeownerInspirationGalleryRecords,
    SyncTaskRecords,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({required String encryptionPassphrase})
    : super(_openConnection(encryptionPassphrase));

  // Public catalog data is replaceable and must not share the business-data
  // file. Reuse the existing Drift schema without moving customer records.
  AppDatabase.galleryCache({required String encryptionPassphrase})
    : super(
        _openConnection(
          encryptionPassphrase,
          fileName: 'homeowner_gallery_cache.sqlite',
        ),
      );

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => MigrationV1.onCreate(migrator),
    onUpgrade: (migrator, from, to) =>
        MigrationV1.onUpgrade(migrator: migrator, from: from, to: to),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> ensureReady() async {
    await customSelect('SELECT 1').getSingle();
  }

  Future<int> clearSyncTasksForOwnerScope(HomeownerOwnerScope scope) {
    return (delete(syncTaskRecords)..where(
          (row) =>
              row.ownerScopeType.equals(scope.scopeTypeValue) &
              row.ownerScopeId.equals(scope.id),
        ))
        .go();
  }

  Future<void> clearHomeownerBusinessDataForOwnerScope(
    HomeownerOwnerScope scope,
  ) async {
    await transaction(() async {
      await (delete(homeownerSavedEstimateRecords)..where(
            (row) =>
                row.ownerScopeType.equals(scope.scopeTypeValue) &
                row.ownerScopeId.equals(scope.id),
          ))
          .go();
      await (delete(homeownerSavedDesignRecords)..where(
            (row) =>
                row.ownerScopeType.equals(scope.scopeTypeValue) &
                row.ownerScopeId.equals(scope.id),
          ))
          .go();
      await (delete(homeownerPurchasedAssetRecords)..where(
            (row) =>
                row.ownerScopeType.equals(scope.scopeTypeValue) &
                row.ownerScopeId.equals(scope.id),
          ))
          .go();
      await (delete(homeownerEstimateDraftRecords)..where(
            (row) =>
                row.ownerScopeType.equals(scope.scopeTypeValue) &
                row.ownerScopeId.equals(scope.id),
          ))
          .go();
      await clearSyncTasksForOwnerScope(scope);
    });
  }
}

LazyDatabase _openConnection(
  String encryptionPassphrase, {
  String fileName = 'homeowner_offline.sqlite',
}) {
  return LazyDatabase(() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final databaseFile = File(path.join(documentsDirectory.path, fileName));
    await _prepareLegacyPlaintextDatabase(
      databaseFile: databaseFile,
      encryptionPassphrase: encryptionPassphrase,
    );
    return NativeDatabase.createInBackground(
      databaseFile,
      setup: (rawDb) {
        rawDb.execute(
          "PRAGMA key = '${_escapeSqlString(encryptionPassphrase)}';",
        );
        assert(_debugCheckHasCipher(rawDb));
      },
    );
  });
}

Future<void> _prepareLegacyPlaintextDatabase({
  required File databaseFile,
  required String encryptionPassphrase,
}) async {
  if (!await databaseFile.exists()) {
    return;
  }

  sqlite3.Database? legacyDatabase;
  try {
    legacyDatabase = sqlite3.sqlite3.open(databaseFile.path);
    legacyDatabase.select('SELECT count(*) FROM sqlite_master;');
    legacyDatabase.execute(
      "PRAGMA rekey = '${_escapeSqlString(encryptionPassphrase)}';",
    );
  } on Object {
    // Already encrypted databases cannot be read without the key here.
  } finally {
    legacyDatabase?.close();
  }
}

bool _debugCheckHasCipher(dynamic database) {
  return database.select('PRAGMA cipher;').isNotEmpty;
}

String _escapeSqlString(String source) {
  return source.replaceAll("'", "''");
}
