import 'package:app/features/architect_workspace/data/designer_library_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
class _Auth extends Mock implements FirebaseAuth {}
class _User extends Mock implements User {}
class _Firestore extends Mock implements FirebaseFirestore {}
class _Storage extends Mock implements FirebaseStorage {}
// ignore: subtype_of_sealed_class
class _Collection extends Mock implements CollectionReference<Map<String, dynamic>> {}
// ignore: subtype_of_sealed_class
class _Document extends Mock implements DocumentReference<Map<String, dynamic>> {}
// ignore: subtype_of_sealed_class
class _Snapshot extends Mock implements DocumentSnapshot<Map<String, dynamic>> {}
void main() {
  for (final status in ['pending', 'approved', 'rejected', 'deleted']) {
    test('$status listing uses server deletion and never deletes media on client', () async {
      final auth = _Auth();
      final user = _User();
      final db = _Firestore();
      final storage = _Storage();
      final collection = _Collection();
      final document = _Document();
      final snapshot = _Snapshot();
      when(() => auth.currentUser).thenReturn(user);
      when(() => user.uid).thenReturn('owner');
      when(() => db.collection('product_drafts')).thenReturn(collection);
      when(() => collection.doc('d')).thenReturn(document);
      when(() => document.get()).thenAnswer((_) async => snapshot);
      when(() => snapshot.data()).thenReturn({'uid': 'owner', 'type': 'architect_design', 'status': status});
      final calls = <String>[];
      final repository = FirestoreDesignerLibraryRepository(auth, db, storage,
        deleteListing: (id) async { calls.add(id); });
      await repository.deleteDraft('d');
      expect(calls, ['d']);
      verifyNever(() => storage.ref(any()));
      when(() => snapshot.data()).thenReturn({'uid': 'other', 'type': 'architect_design'});
      await expectLater(repository.deleteDraft('d'), throwsStateError);
      expect(calls, ['d']);
      when(() => document.get()).thenAnswer((_) async {
        when(() => auth.currentUser).thenReturn(null);
        return snapshot;
      });
      await expectLater(repository.deleteDraft('d'), throwsStateError);
    });
  }
}
