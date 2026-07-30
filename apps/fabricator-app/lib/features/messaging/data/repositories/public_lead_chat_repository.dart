import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/messaging/data/datasources/messaging_remote_datasource.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PublicLeadChatRepository {
  PublicLeadChatRepository(this._remoteDataSource);

  final MessagingRemoteDataSource _remoteDataSource;

  Stream<Result<PublicLeadChatSnapshot>> watchThread(String threadId) async* {
    final uid = _remoteDataSource.currentUserId() ?? '';
    if (uid.isEmpty) {
      yield const Success(
        PublicLeadChatSnapshot(
          availability: MessagingAvailability.requiresSignIn,
          currentUserId: '',
          threadId: '',
          peerTitle: 'Homeowner',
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
        .watchPublicLeadMessages(normalizedThreadId)
        .listen(
          (docs) {
            messages = docs
                .map(
                  (doc) => PublicLeadChatMessage(
                    id: doc.id,
                    senderId: (doc.data()['senderId'] ?? '').toString(),
                    text: (doc.data()['text'] ?? '').toString(),
                    createdAt: _dateTimeFromAny(doc.data()['createdAt']),
                    messageType: (doc.data()['messageType'] ?? 'text')
                        .toString(),
                    imageBase64: (doc.data()['imageBase64'] ?? '').toString(),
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

  Future<Result<void>> sendMessage({
    required String threadId,
    required String text,
  }) async {
    final uid = _remoteDataSource.currentUserId() ?? '';
    if (uid.isEmpty) {
      return const ResultFailure(AuthFailure('Sign in again to continue.'));
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const ResultFailure(
        ValidationFailure('Write your message first.'),
      );
    }
    try {
      await _remoteDataSource.sendPublicLeadMessage(
        threadId: threadId,
        uid: uid,
        text: trimmed,
      );
      return const Success<void>(null);
    } catch (error) {
      return ResultFailure(PersistenceFailure('$error'));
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
