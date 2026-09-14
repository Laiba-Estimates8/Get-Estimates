// Firestore SDK interfaces are mocked only to verify transaction wiring.
// ignore_for_file: subtype_of_sealed_class

import 'package:app/features/estimates/shared/data/datasources/estimate_publish_remote_datasource.dart';
import 'package:app/features/estimates/shared/data/repositories/estimate_publish_repository_impl.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Auth extends Mock implements FirebaseAuth {}

class _Firestore extends Mock implements FirebaseFirestore {}

class _User extends Mock implements User {}

class _Collection extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

class _Document extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

class _Snapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

class _Transaction extends Mock implements Transaction {}

void main() {
  test(
    'retry reuses one atomic estimate and notification with complete payload',
    () async {
      final auth = _Auth();
      final user = _User();
      final firestore = _Firestore();
      final estimates = _Collection();
      final notifications = _Collection();
      final estimateRef = _Document();
      final notificationRef = _Document();
      final snapshot = _Snapshot();
      final transaction = _Transaction();
      var exists = false;
      final written = <Map<String, dynamic>>[];
      final estimateIds = <String>[];
      when(() => auth.currentUser).thenReturn(user);
      when(() => user.uid).thenReturn('owner');
      when(() => firestore.collection('saved_estimates')).thenReturn(estimates);
      when(
        () => firestore.collection('notifications'),
      ).thenReturn(notifications);
      when(() => estimates.doc(any())).thenAnswer((call) {
        estimateIds.add(call.positionalArguments.single as String);
        return estimateRef;
      });
      when(() => notifications.doc(any())).thenReturn(notificationRef);
      when(() => snapshot.exists).thenAnswer((_) => exists);
      when(
        () => transaction.get<Map<String, dynamic>>(estimateRef),
      ).thenAnswer((_) async => snapshot);
      when(
        () => transaction.set<Map<String, dynamic>>(estimateRef, any()),
      ).thenAnswer((call) {
        written.add(call.positionalArguments[1] as Map<String, dynamic>);
        exists = true;
        return transaction;
      });
      when(
        () => transaction.set<Map<String, dynamic>>(notificationRef, any()),
      ).thenReturn(transaction);
      registerFallbackValue((Transaction _) async {});
      when(() => firestore.runTransaction<void>(any())).thenAnswer((
        call,
      ) async {
        await (call.positionalArguments.first
            as Future<void> Function(Transaction))(transaction);
      });
      final source = EstimatePublishRemoteDataSource(auth, firestore);
      const draft = EstimateDraft(
        designId: 'window',
        title: 'Window estimate',
        productId: 'product',
        windowEstimates: [
          {'width': '10.5', 'height': '9', 'mesh': true},
        ],
      );
      await source.saveEstimate(draft, total: 14175);
      await source.saveEstimate(draft, total: 14175);
      expect(estimateIds.toSet(), hasLength(1));
      expect(estimateIds.first, startsWith('owner_'));
      expect(written, hasLength(1));
      expect(written.single['windowEstimates'], draft.windowEstimates);
      expect(written.single['productId'], 'product');
      verify(
        () => transaction.set<Map<String, dynamic>>(notificationRef, any()),
      ).called(1);
    },
  );
  test('signed-out saves and unsupported publish propagate failure', () async {
    final auth = _Auth();
    final firestore = _Firestore();
    when(() => auth.currentUser).thenReturn(null);
    final repository = EstimatePublishRepositoryImpl(
      EstimatePublishRemoteDataSource(auth, firestore),
    );
    await expectLater(
      repository.saveEstimate(
        const EstimateDraft(designId: 'draft', title: 'Draft'),
        total: 100,
      ),
      throwsStateError,
    );
    await expectLater(
      repository.publishSavedProject(
        const SavedProject(
          designId: 'draft',
          title: 'Draft',
          status: 'Open',
          windowsText: '1 window',
        ),
      ),
      throwsStateError,
    );
    verifyZeroInteractions(firestore);
  });
}
