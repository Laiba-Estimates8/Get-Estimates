// SDK objects are mocked only at this boundary.
// ignore_for_file: subtype_of_sealed_class
import 'dart:async';
import 'package:app/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:app/features/notifications/data/models/notifications_remote_snapshot.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Auth extends Mock implements FirebaseAuth {}

class _User extends Mock implements User {}

class _Firestore extends Mock implements FirebaseFirestore {}

class _Collection extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

class _Query extends Mock implements Query<Map<String, dynamic>> {}

class _Snapshot extends Mock implements QuerySnapshot<Map<String, dynamic>> {}

void main() {
  test(
    'slow cancellation cannot reconnect an old notification account',
    () async {
      final auth = _Auth();
      final firestore = _Firestore();
      final collection = _Collection();
      final authEvents = StreamController<User?>();
      final cancellation = Completer<void>();
      final first = StreamController<QuerySnapshot<Map<String, dynamic>>>(
        onCancel: () => cancellation.future,
      );
      final latest = StreamController<QuerySnapshot<Map<String, dynamic>>>();
      final queries = <String, _Query>{};
      when(() => auth.authStateChanges()).thenAnswer((_) => authEvents.stream);
      when(() => firestore.collection('notifications')).thenReturn(collection);
      for (final id in ['a', 'b', 'c']) {
        final query = _Query();
        queries[id] = query;
        when(
          () => collection.where('targetUserId', isEqualTo: id),
        ).thenReturn(query);
        when(
          () => query.snapshots(),
        ).thenAnswer((_) => id == 'a' ? first.stream : latest.stream);
      }
      final emitted = <NotificationsRemoteSnapshot>[];
      final subscription = NotificationsRemoteDataSource(
        auth,
        firestore,
      ).watchNotifications().listen(emitted.add);
      Future<void> signIn(String id) async {
        final user = _User();
        when(() => user.uid).thenReturn(id);
        authEvents.add(user);
        await Future<void>.delayed(Duration.zero);
      }

      await signIn('a');
      await signIn('b');
      await signIn('c');
      cancellation.complete();
      await Future<void>.delayed(Duration.zero);
      final snapshot = _Snapshot();
      when(() => snapshot.docs).thenReturn([]);
      latest.add(snapshot);
      await Future<void>.delayed(Duration.zero);
      expect(emitted.last.currentUserId, 'c');
      verifyNever(() => queries['b']!.snapshots());
      verify(() => queries['c']!.snapshots()).called(1);
      await subscription.cancel();
      await authEvents.close();
      await first.close();
      await latest.close();
    },
  );
}
