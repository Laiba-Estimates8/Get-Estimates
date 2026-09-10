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

// Test doubles exercise SDK boundaries without a live Firebase project.
// ignore: subtype_of_sealed_class
class _Collection extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _Document extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _Snapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

class _Transaction extends Mock implements Transaction {}

class _Reference extends Mock implements Reference {}

void main() {
  late _Auth auth;
  late _User user;
  late _Firestore firestore;
  late _Storage storage;
  late _Document document;
  late _Transaction transaction;
  late _Snapshot snapshot;
  late FirestoreDesignerLibraryRepository repository;
  setUpAll(() {
    registerFallbackValue((Transaction _) async => <String>{});
  });
  setUp(() {
    auth = _Auth();
    user = _User();
    firestore = _Firestore();
    storage = _Storage();
    final collection = _Collection();
    document = _Document();
    transaction = _Transaction();
    snapshot = _Snapshot();
    when(() => auth.currentUser).thenReturn(user);
    when(() => user.uid).thenReturn('designer');
    when(() => firestore.collection('product_drafts')).thenReturn(collection);
    when(() => collection.doc('draft')).thenReturn(document);
    when(() => transaction.get(document)).thenAnswer((_) async => snapshot);
    when(() => transaction.delete(document)).thenReturn(transaction);
    when(() => firestore.runTransaction<Set<String>>(any())).thenAnswer(
      (call) =>
          (call.positionalArguments.first
              as Future<Set<String>> Function(Transaction))(transaction),
    );
    repository = FirestoreDesignerLibraryRepository(auth, firestore, storage);
  });

  for (final fields in [
    {'uid': 'other', 'type': 'architect_design', 'status': 'pending'},
    {'uid': 'designer', 'type': 'architect_design', 'status': 'approved'},
    {'uid': 'designer', 'type': 'product', 'status': 'pending'},
  ]) {
    test('rejects invalid ownership/type/status: $fields', () async {
      when(() => snapshot.data()).thenReturn(fields);
      await expectLater(repository.deleteDraft('draft'), throwsStateError);
      verifyNever(() => transaction.delete(document));
      verifyNever(() => storage.ref(any()));
    });
  }

  test('deletes committed draft before cleaning only owned media', () async {
    const owned = 'architect_designs/designer/image.jpg';
    final reference = _Reference();
    when(() => snapshot.data()).thenReturn({
      'uid': 'designer',
      'type': 'architect_design',
      'status': 'pending',
      'assetPaths': [owned, 'architect_designs/other/image.jpg'],
    });
    when(() => storage.ref(owned)).thenReturn(reference);
    when(() => reference.delete()).thenAnswer((_) async {
      verify(() => transaction.delete(document)).called(1);
    });
    await repository.deleteDraft('draft');
    verify(() => reference.delete()).called(1);
    verifyNever(() => storage.ref('architect_designs/other/image.jpg'));
  });

  test('account switch after read prevents draft deletion', () async {
    when(() => transaction.get(document)).thenAnswer((_) async {
      when(() => auth.currentUser).thenReturn(null);
      return snapshot;
    });
    await expectLater(repository.deleteDraft('draft'), throwsStateError);
    verifyNever(() => transaction.delete(document));
  });
}
