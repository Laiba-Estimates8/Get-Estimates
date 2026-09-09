import 'dart:io';

import 'package:app/features/messaging/data/datasources/public_lead_retry_store.dart';
import 'package:app/features/messaging/data/datasources/messaging_remote_datasource.dart';
import 'package:app/features/messaging/data/repositories/public_lead_chat_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:hive/hive.dart';

class _Remote extends Mock implements MessagingRemoteDataSource {}

class _Firestore extends Mock implements FirebaseFirestore {}

void main() {
  late Directory directory;
  late PublicLeadRetryStore retryStore;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('public-lead-retry-');
    Hive.init(directory.path);
    retryStore = PublicLeadRetryStore();
  });
  tearDown(() async {
    await retryStore.close();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test(
    'failed sends retain identity after restart; new sends get a new identity',
    () async {
      final remote = _Remote();
      final firestore = _Firestore();
      when(() => remote.currentUserId()).thenReturn('fabricator');
      var sequence = 0;
      var fail = true;
      final ids = <String>[];
      when(
        () => remote.sendPublicLeadMessage(
          threadId: 'thread',
          uid: 'fabricator',
          text: 'Hello',
          messageId: any(named: 'messageId'),
          imageBase64: null,
        ),
      ).thenAnswer((invocation) async {
        ids.add(invocation.namedArguments[#messageId] as String);
        if (fail) throw StateError('Connection interrupted');
      });
      var repository = PublicLeadChatRepository(
        remote,
        firestore,
        createMessageId: () => 'message-${++sequence}',
        retryStore: retryStore,
      );
      await repository.sendMessage(threadId: 'thread', text: 'Hello');
      await retryStore.close();
      retryStore = PublicLeadRetryStore();
      repository = PublicLeadChatRepository(
        remote,
        firestore,
        createMessageId: () => 'message-${++sequence}',
        retryStore: retryStore,
      );
      fail = false;
      await repository.sendMessage(threadId: 'thread', text: 'Hello');
      await repository.sendMessage(threadId: 'thread', text: 'Hello');
      expect(ids, ['message-1', 'message-1', 'message-2']);
    },
  );

  test('retry fingerprints isolate users, threads and media', () {
    String key(String uid, String thread, String? image) =>
        retryStore.fingerprint(
          uid: uid,
          threadId: thread,
          text: 'Hello',
          imageBase64: image,
        );
    expect({
      key('a', 'one', null),
      key('b', 'one', null),
      key('a', 'two', null),
      key('a', 'one', 'photo'),
    }, hasLength(4));
    expect(key('a', 'one', null), isNot(contains('Hello')));
  });

  test('concurrent acquisition shares one durable identity', () async {
    var sequence = 0;
    final ids = await Future.wait(
      List.generate(
        8,
        (_) => retryStore.acquire('fingerprint', () => 'id-${++sequence}'),
      ),
    );
    expect(ids.toSet(), {'id-1'});
    await retryStore.complete('fingerprint', 'older-id');
    expect(await retryStore.acquire('fingerprint', () => 'new'), 'id-1');
  });

  test(
    'account switch during local persistence prevents remote send',
    () async {
      final remote = _Remote();
      var reads = 0;
      when(
        () => remote.currentUserId(),
      ).thenAnswer((_) => ++reads == 1 ? 'a' : 'b');
      final repository = PublicLeadChatRepository(
        remote,
        _Firestore(),
        createMessageId: () => 'id',
        retryStore: retryStore,
      );
      await repository.sendMessage(threadId: 'thread', text: 'Hello');
      verifyNever(
        () => remote.sendPublicLeadMessage(
          threadId: any(named: 'threadId'),
          uid: any(named: 'uid'),
          text: any(named: 'text'),
          messageId: any(named: 'messageId'),
          imageBase64: any(named: 'imageBase64'),
        ),
      );
    },
  );
}
