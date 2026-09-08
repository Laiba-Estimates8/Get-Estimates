import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_estimates_chat/get_estimates_chat.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeFirebaseFirestore db;
  late MockFirebaseAuth auth;
  late FirestoreDesignerConversation repository;
  late ConversationCubit cubit;
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 60));
  Future<void> seed(int from, int to) async {
    final batch = db.batch();
    for (var i = from; i < to; i++) {
      batch.set(
        db.doc(
          'architect_inquiries/chat/messages/m${i.toString().padLeft(4, '0')}',
        ),
        {
          'senderId': 'homeowner',
          'text': 'Message $i',
          'createdAt': Timestamp.fromMillisecondsSinceEpoch(i * 1000),
        },
      );
    }
    await batch.commit();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = FakeFirebaseFirestore();
    auth = MockFirebaseAuth(
      mockUser: MockUser(uid: 'homeowner'),
      signedIn: true,
    );
    await db.doc('architect_inquiries/chat').set({'status': 'new'});
    repository = FirestoreDesignerConversation(
      inquiryId: 'chat',
      senderRole: 'homeowner',
      firestore: db,
      auth: auth,
    );
  });
  tearDown(() async {
    await cubit.close();
  });

  test(
    'loads 50 at a time and preserves all rows without duplicates',
    () async {
      await seed(0, 123);
      cubit = ConversationCubit(ConversationActions(repository));
      await settle();
      expect(cubit.state.messages.length, 50);
      expect(cubit.state.messages.first.id, 'm0073');
      await cubit.loadEarlier();
      await settle();
      expect(cubit.state.messages.length, 100);
      await cubit.loadEarlier();
      await settle();
      expect(cubit.state.messages.length, 123);
      expect(cubit.state.hasEarlier, false);
      expect(cubit.state.messages.map((m) => m.id).toSet().length, 123);
    },
  );
  test(
    'a burst larger than live window does not lose intervening messages',
    () async {
      await seed(0, 50);
      cubit = ConversationCubit(ConversationActions(repository));
      await settle();
      await seed(50, 180);
      await settle();
      expect(cubit.state.messages.length, 180);
      expect(cubit.state.messages.last.id, 'm0179');
    },
  );
  test('logout clears visible history and rejects sends', () async {
    await seed(0, 3);
    cubit = ConversationCubit(ConversationActions(repository));
    await settle();
    await auth.signOut();
    await settle();
    expect(cubit.state.messages, isEmpty);
    await expectLater(cubit.send(text: 'Private'), throwsStateError);
  });
  test('message and parent preview update atomically', () async {
    cubit = ConversationCubit(ConversationActions(repository));
    await settle();
    await cubit.send(text: 'Hello');
    await settle();
    expect(cubit.state.messages.single.text, 'Hello');
    final parent = (await db.doc('architect_inquiries/chat').get()).data()!;
    expect(parent['homeownerMessage'], 'Hello');
    expect(parent['architectUnread'], true);
    expect(parent['homeownerUnread'], false);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });
  test(
    'validation prevents oversized text and photos reaching storage',
    () async {
      cubit = ConversationCubit(ConversationActions(repository));
      await expectLater(cubit.send(text: 'x' * 16001), throwsArgumentError);
      await expectLater(
        cubit.send(text: 'Photo', imageBase64: 'x' * 800001),
        throwsArgumentError,
      );
      expect(
        (await db.collection('architect_inquiries/chat/messages').get()).docs,
        isEmpty,
      );
    },
  );
  test('server deletion clears an empty live window', () async {
    await seed(0, 1);
    cubit = ConversationCubit(ConversationActions(repository));
    await settle();
    await db.doc('architect_inquiries/chat/messages/m0000').delete();
    await settle();
    expect(cubit.state.messages, isEmpty);
  });
  test('same-timestamp windows retain stable document ordering', () async {
    final batch = db.batch();
    for (var i = 0; i < 125; i++) {
      batch.set(
        db.doc(
          'architect_inquiries/chat/messages/m${i.toString().padLeft(4, '0')}',
        ),
        {'senderId': 'homeowner', 'text': '$i', 'createdAt': Timestamp(1, 0)},
      );
    }
    await batch.commit();
    cubit = ConversationCubit(ConversationActions(repository));
    await settle();
    await cubit.loadEarlier();
    await cubit.loadEarlier();
    await settle();
    expect(cubit.state.messages.length, 125);
    expect(cubit.state.messages.first.id, 'm0000');
    expect(cubit.state.messages.last.id, 'm0124');
  });
  test('read receipt cannot acknowledge a newer unseen message', () async {
    await db.doc('architect_inquiries/chat').update({
      'lastMessageAt': Timestamp(20, 0),
      'homeownerUnread': true,
    });
    cubit = ConversationCubit(ConversationActions(repository));
    expect(
      await cubit.markRead(DateTime.fromMillisecondsSinceEpoch(10000)),
      false,
    );
    expect(
      (await db.doc('architect_inquiries/chat').get())
          .data()!['homeownerUnread'],
      true,
    );
    expect(
      await cubit.markRead(DateTime.fromMillisecondsSinceEpoch(20000)),
      true,
    );
    expect(
      (await db.doc('architect_inquiries/chat').get())
          .data()!['homeownerUnread'],
      false,
    );
  });
  test(
    'persisted retry identity prevents duplicate after uncertain acknowledgement',
    () async {
      final signature = sha256.convert(
        utf8.encode(
          jsonEncode(['homeowner', 'architect_inquiries/chat', 'Hello', null]),
        ),
      );
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        'designer_chat_operation:$signature',
        'existing-operation',
      );
      await db.doc('architect_inquiries/chat/messages/existing-operation').set({
        'senderId': 'homeowner',
        'text': 'Hello',
        'createdAt': Timestamp(1, 0),
      });
      cubit = ConversationCubit(ConversationActions(repository));
      await cubit.send(text: 'Hello');
      expect(
        (await db.collection('architect_inquiries/chat/messages').get())
            .docs
            .length,
        1,
      );
      expect(preferences.getKeys(), isEmpty);
    },
  );
}
