// Firestore SDK types are mocked only at this test boundary.
// ignore_for_file: subtype_of_sealed_class
import 'package:app/features/auth/data/datasources/professional_access_remote_datasource.dart';
import 'package:app/features/auth/data/datasources/designer_access_remote_datasource.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_test/flutter_test.dart';

class _Firestore extends Mock implements FirebaseFirestore {}

class _Auth extends Mock implements FirebaseAuth {}

class _User extends Mock implements User {}

class _Collection extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

class _Document extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

class _Snapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

void main() {
  test('account restrictions override approved KYC for both roles', () async {
    registerFallbackValue(const GetOptions());
    final firestore = _Firestore();
    final auth = _Auth();
    final user = _User();
    when(() => auth.currentUser).thenReturn(user);
    when(() => user.uid).thenReturn('owner');
    var accountStatus = '';
    for (final name in [
      'users',
      'fabricators_verification',
      'architect_verification',
      'fabricators',
    ]) {
      final collection = _Collection();
      final document = _Document();
      final snapshot = _Snapshot();
      when(() => firestore.collection(name)).thenReturn(collection);
      when(() => collection.doc('owner')).thenReturn(document);
      when(() => document.get(any())).thenAnswer((_) async => snapshot);
      when(() => document.get()).thenAnswer((_) async => snapshot);
      when(() => snapshot.data()).thenAnswer(
        (_) => name == 'users'
            ? {
                'role': 'fabricator',
                'roles': ['architect'],
                'accountStatus': accountStatus,
              }
            : {'status': 'approved'},
      );
    }
    for (final status in [
      'suspended',
      'disabled',
      'pending_deletion',
      'deleted',
      'rejected',
    ]) {
      accountStatus = status;
      final professional = await ProfessionalAccessRemoteDataSource(
        auth: auth,
        firestore: firestore,
      ).load(ProfessionalRole.fabricator);
      final designer = await DesignerAccessRemoteDataSource(
        auth: auth,
        firestore: firestore,
      ).load();
      expect(
        professional.verificationStatus,
        ProfessionalVerificationStatus.rejected,
      );
      expect(
        designer.verificationStatus,
        ProfessionalVerificationStatus.rejected,
      );
    }
  });
}
