import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/messaging/data/datasources/messaging_remote_datasource.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/repositories/public_lead_conversation.dart';
import '../datasources/public_lead_retry_store.dart';

class PublicLeadChatRepository implements PublicLeadConversation {
  PublicLeadChatRepository(
    this._remoteDataSource,
    this._firestore, {
    String Function()? createMessageId,
    PublicLeadRetryStore? retryStore,
  }) : _retryStore = retryStore ?? PublicLeadRetryStore.instance,
       _createMessageId =
           createMessageId ??
           (() => _firestore.collection('fabricator_public_threads').doc().id);

  final String Function() _createMessageId;

  final MessagingRemoteDataSource _remoteDataSource;
  final FirebaseFirestore _firestore;
  final PublicLeadRetryStore _retryStore;

  @override
  Stream<Result<PublicLeadChatSnapshot>> watchThread(
    String threadId, {
    int limit = 50,
  }) async* {
    final uid = _remoteDataSource.currentUserId() ?? '';
    if (uid.isEmpty) {
      yield const Success(
        PublicLeadChatSnapshot(
          availability: MessagingAvailability.requiresSignIn,
          currentUserId: '',
          threadId: '',
          peerTitle: 'Homeowner',
          peerUserId: '',
          avatarUrl: '',
          replyEnabled: false,
          subscriptionStatus: '',
          messages: <PublicLeadChatMessage>[],
        ),
      );
      return;
    }

    final normalizedThreadId = threadId.trim();
    if (normalizedThreadId.isEmpty) {
      yield const ResultFailure(
        ValidationFailure('This public lead conversation is unavailable.'),
      );
      return;
    }

    final controller = StreamController<Result<PublicLeadChatSnapshot>>();
    Map<String, dynamic>? threadData;
    List<PublicLeadChatMessage> messages = const <PublicLeadChatMessage>[];

    void emitCurrent() {
      final data = threadData ?? const <String, dynamic>{};
      controller.add(
        Success(
          PublicLeadChatSnapshot(
            availability: MessagingAvailability.available,
            currentUserId: uid,
            threadId: normalizedThreadId,
            peerTitle: _firstNonEmpty([data['homeownerName'], 'Homeowner']),
            peerUserId: _firstNonEmpty([data['homeownerId']]),
            avatarUrl: _firstNonEmpty([data['homeownerAvatarUrl']]),
            replyEnabled: _boolFromAny(data['fabricatorReplyEnabled']) ?? false,
            subscriptionStatus: (data['subscriptionPublicStatus'] ?? '')
                .toString()
                .trim(),
            messages: messages,
          ),
        ),
      );
    }

    final threadSub = _remoteDataSource
        .watchPublicLeadThread(normalizedThreadId)
        .listen(
          (snapshot) {
            threadData = snapshot.data();
            emitCurrent();
          },
          onError: (Object error, StackTrace stackTrace) {
            controller.add(ResultFailure(PersistenceFailure('$error')));
          },
        );
    final messageSub = _remoteDataSource
        .watchPublicLeadMessages(normalizedThreadId, limit: limit)
        .listen(
          (docs) {
            messages = docs.reversed
                .map(
                  (doc) => PublicLeadChatMessage(
                    id: doc.id,
                    senderId: (doc.data()['senderId'] ?? '').toString(),
                    text: (doc.data()['text'] ?? '').toString(),
                    createdAt: _dateTimeFromAny(doc.data()['createdAt']),
                    messageType: (doc.data()['messageType'] ?? 'text')
                        .toString(),
                    imageBase64: (doc.data()['imageBase64'] ?? '').toString(),
                    product: doc.data()['product'] is Map
                        ? Map<String, dynamic>.from(
                            doc.data()['product'] as Map,
                          )
                        : null,
                  ),
                )
                .toList(growable: false);
            emitCurrent();
          },
          onError: (Object error, StackTrace stackTrace) {
            controller.add(ResultFailure(PersistenceFailure('$error')));
          },
        );

    controller.onCancel = () async {
      await threadSub.cancel();
      await messageSub.cancel();
    };

    yield* controller.stream;
  }

  @override
  Future<Result<void>> sendMessage({
    required String threadId,
    required String text,
    String? imageBase64,
  }) async {
    final uid = _remoteDataSource.currentUserId() ?? '';
    if (uid.isEmpty) {
      return const ResultFailure(AuthFailure('Sign in again to continue.'));
    }
    final trimmed = text.trim();
    final normalizedThreadId = threadId.trim();
    if (normalizedThreadId.isEmpty || normalizedThreadId.contains('/')) {
      return const ResultFailure(
        ValidationFailure('This public lead conversation is unavailable.'),
      );
    }
    if (trimmed.isEmpty) {
      return const ResultFailure(
        ValidationFailure('Write your message first.'),
      );
    }
    try {
      final key = _retryStore.fingerprint(
        uid: uid,
        threadId: normalizedThreadId,
        text: trimmed,
        imageBase64: imageBase64,
      );
      final messageId = await _retryStore.acquire(key, _createMessageId);
      if (_remoteDataSource.currentUserId() != uid) {
        return const ResultFailure(AuthFailure('Sign in again to continue.'));
      }
      await _remoteDataSource.sendPublicLeadMessage(
        threadId: normalizedThreadId,
        uid: uid,
        text: trimmed,
        imageBase64: imageBase64,
        messageId: messageId,
      );
      await _retryStore.complete(key, messageId);
      return const Success<void>(null);
    } catch (error) {
      return ResultFailure(PersistenceFailure('$error'));
    }
  }

  @override
  Future<Result<void>> reportConversation({
    required String threadId,
    required String reportedUserId,
    required String reason,
  }) async {
    final uid = _remoteDataSource.currentUserId() ?? '';
    final trimmedReason = reason.trim();
    if (uid.isEmpty || reportedUserId.isEmpty || trimmedReason.length < 3) {
      return const ResultFailure(
        ValidationFailure('Choose a reason before submitting the report.'),
      );
    }
    try {
      await _firestore.collection('content_reports').add(<String, dynamic>{
        'reporterId': uid,
        'reportedUserId': reportedUserId,
        'targetType': 'fabricator_public_thread',
        'targetId': threadId,
        'reason': trimmedReason,
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
      return const Success<void>(null);
    } catch (_) {
      return const ResultFailure(
        PersistenceFailure('The report could not be submitted. Try again.'),
      );
    }
  }

  @override
  Future<Result<void>> blockUser(String blockedUserId) async {
    final uid = _remoteDataSource.currentUserId() ?? '';
    if (uid.isEmpty || blockedUserId.isEmpty || uid == blockedUserId) {
      return const ResultFailure(
        ValidationFailure('This user cannot be blocked.'),
      );
    }
    try {
      await _firestore
          .collection('user_blocks')
          .doc('${uid}_$blockedUserId')
          .set(<String, dynamic>{
            'blockerId': uid,
            'blockedId': blockedUserId,
            'source': 'conversation',
            'createdAt': FieldValue.serverTimestamp(),
          });
      return const Success<void>(null);
    } catch (_) {
      return const ResultFailure(
        PersistenceFailure('This user could not be blocked. Try again.'),
      );
    }
  }

  static bool? _boolFromAny(dynamic value) {
    if (value is bool) return value;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true') return true;
      if (normalized == 'false') return false;
    }
    return null;
  }

  static DateTime? _dateTimeFromAny(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static String _firstNonEmpty(List<Object?> values) {
    for (final value in values) {
      final text = (value ?? '').toString().trim();
      if (text.isNotEmpty) return text;
    }
    return '';
  }
}
