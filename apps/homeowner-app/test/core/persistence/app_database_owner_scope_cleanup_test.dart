import 'package:app/core/persistence/database/app_database.dart';
import 'package:app/shared/models/homeowner_owner_scope.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppDatabase owner-scope cleanup', () {
    late AppDatabase database;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await database.close();
    });

    test('clears only user-scoped homeowner business rows and sync tasks', () async {
      await database.ensureReady();
      final userScope = const HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.user,
        id: 'uid-1',
      );
      final guestScope = const HomeownerOwnerScope(
        type: HomeownerOwnerScopeType.guest,
        id: 'guest-1',
      );
      final now = DateTime(2026, 7, 11, 12);

      await database.into(database.homeownerSavedEstimateRecords).insert(
            HomeownerSavedEstimateRecordsCompanion.insert(
              localId: 'user-estimate',
              ownerScopeType: userScope.scopeTypeValue,
              ownerScopeId: userScope.id,
              title: 'User Estimate',
              detailPayloadJson: '{}',
              syncStatus: 'synced',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await database.into(database.homeownerSavedEstimateRecords).insert(
            HomeownerSavedEstimateRecordsCompanion.insert(
              localId: 'guest-estimate',
              ownerScopeType: guestScope.scopeTypeValue,
              ownerScopeId: guestScope.id,
              title: 'Guest Estimate',
              detailPayloadJson: '{}',
              syncStatus: 'synced',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await database.into(database.homeownerSavedDesignRecords).insert(
            HomeownerSavedDesignRecordsCompanion.insert(
              designId: 'user-design',
              ownerScopeType: userScope.scopeTypeValue,
              ownerScopeId: userScope.id,
              title: 'User Design',
              previewImageUrl: '',
              syncStatus: 'synced',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await database.into(database.homeownerPurchasedAssetRecords).insert(
            HomeownerPurchasedAssetRecordsCompanion.insert(
              productId: 'user-asset',
              ownerScopeType: userScope.scopeTypeValue,
              ownerScopeId: userScope.id,
              title: 'User Asset',
              subtitle: '',
              previewImageUrl: '',
              syncStatus: 'synced',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await database.into(database.homeownerEstimateDraftRecords).insert(
            HomeownerEstimateDraftRecordsCompanion.insert(
              draftId: 'user-draft',
              ownerScopeType: userScope.scopeTypeValue,
              ownerScopeId: userScope.id,
              flowType: 'windows',
              draftKey: 'draft:user',
              payloadJson: '{}',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await database.into(database.syncTaskRecords).insert(
            SyncTaskRecordsCompanion.insert(
              id: 'sync-user',
              ownerScopeType: userScope.scopeTypeValue,
              ownerScopeId: userScope.id,
              entityType: 'saved_estimate',
              entityLocalId: 'user-estimate',
              operation: 'create',
              status: 'pending',
              idempotencyKey: userScope.idempotencyKey(
                entityType: 'saved_estimate',
                localId: 'user-estimate',
              ),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await database.into(database.syncTaskRecords).insert(
            SyncTaskRecordsCompanion.insert(
              id: 'sync-guest',
              ownerScopeType: guestScope.scopeTypeValue,
              ownerScopeId: guestScope.id,
              entityType: 'saved_estimate',
              entityLocalId: 'guest-estimate',
              operation: 'create',
              status: 'pending',
              idempotencyKey: guestScope.idempotencyKey(
                entityType: 'saved_estimate',
                localId: 'guest-estimate',
              ),
              createdAt: now,
              updatedAt: now,
            ),
          );

      await database.clearHomeownerBusinessDataForOwnerScope(userScope);

      expect(
        await database.select(database.homeownerSavedEstimateRecords).get(),
        hasLength(1),
      );
      expect(
        (await database.select(database.homeownerSavedEstimateRecords).get())
            .single
            .localId,
        'guest-estimate',
      );
      expect(
        await database.select(database.homeownerSavedDesignRecords).get(),
        isEmpty,
      );
      expect(
        await database.select(database.homeownerPurchasedAssetRecords).get(),
        isEmpty,
      );
      expect(
        await database.select(database.homeownerEstimateDraftRecords).get(),
        isEmpty,
      );
      final syncRows = await database.select(database.syncTaskRecords).get();
      expect(syncRows, hasLength(1));
      expect(syncRows.single.id, 'sync-guest');
    });
  });
}
