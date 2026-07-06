import 'dart:async';

import 'package:app/features/messaging/data/models/support_chat_message_remote_model.dart';
import 'package:app/features/messaging/data/models/support_thread_remote_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MessagingRemoteDataSource {
  MessagingRemoteDataSource(this._auth, this._firestore, this._functions);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  String? currentUserId() => _auth.currentUser?.uid;

  String supportThreadIdForUser(String uid) => 'fabricator_support_$uid';

  Stream<Map<String, dynamic>?> watchCurrentUserData(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map(
      (snapshot) => snapshot.data(),
    );
  }

  Stream<SupportThreadRemoteModel> watchSupportThreadSummary(String uid) {
    return _pollSupportThreadState<SupportThreadRemoteModel>(
      uid,
      (state) => SupportThreadRemoteModel(
        threadId: state.threadId,
        lastMessage: state.lastMessage,
        updatedAt: state.updatedAt,
      ),
    );
  }

  Stream<List<SupportChatMessageRemoteModel>> watchSupportMessages(String uid) {
    return _pollSupportThreadState<List<SupportChatMessageRemoteModel>>(
      uid,
      (state) => state.messages,
    );
  }

  Future<void> ensureSupportThread(String uid) async {
    final callable = _functions.httpsCallable('ensureFabricatorSupportThread');
    await callable.call<Map<String, dynamic>>(<String, dynamic>{'uid': uid});
  }

  Future<void> sendSupportMessage({
    required String uid,
    required String text,
  }) async {
    final callable = _functions.httpsCallable('sendFabricatorSupportMessage');
    await callable.call<Map<String, dynamic>>(<String, dynamic>{
      'uid': uid,
      'text': text,
    });
  }

  Stream<T> _pollSupportThreadState<T>(
    String uid,
    T Function(_SupportThreadState state) selector,
  ) {
    final controller = StreamController<T>();
    Timer? timer;
    bool loading = false;

    Future<void> load() async {
      if (loading) return;
      loading = true;
      try {
        final state = await _loadSupportThreadState(uid);
        if (!controller.isClosed) {
          controller.add(selector(state));
        }
      } catch (error, stackTrace) {
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      } finally {
        loading = false;
      }
    }

    controller.onListen = () {
      unawaited(load());
      timer = Timer.periodic(const Duration(seconds: 3), (_) {
        unawaited(load());
      });
    };
    controller.onCancel = () async {
      timer?.cancel();
    };

    return controller.stream;
  }

  Future<_SupportThreadState> _loadSupportThreadState(String uid) async {
    final callable = _functions.httpsCallable('getFabricatorSupportThread');
    final response = await callable.call<Map<String, dynamic>>(
      <String, dynamic>{'uid': uid},
    );
    final data = Map<String, dynamic>.from(response.data);
    final rawMessages = (data['messages'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Object?>()
        .map((entry) => Map<String, dynamic>.from(entry! as Map))
        .map(
          (entry) => SupportChatMessageRemoteModel(
            id: (entry['id'] ?? '').toString(),
            senderId: (entry['senderId'] ?? '').toString(),
            text: (entry['text'] ?? '').toString(),
            createdAt: _toDateTimeFromMillis(entry['createdAtMillis']),
          ),
        )
        .toList(growable: false);
    return _SupportThreadState(
      threadId: (data['threadId'] ?? supportThreadIdForUser(uid)).toString(),
      lastMessage: (data['lastMessage'] ?? '').toString(),
      updatedAt: _toDateTimeFromMillis(data['updatedAtMillis']),
      messages: rawMessages,
    );
  }

  DateTime? _toDateTimeFromMillis(dynamic value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    if (value is double) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    }
    return null;
  }
}

class _SupportThreadState {
  const _SupportThreadState({
    required this.threadId,
    required this.lastMessage,
    required this.updatedAt,
    required this.messages,
  });

  final String threadId;
  final String lastMessage;
  final DateTime? updatedAt;
  final List<SupportChatMessageRemoteModel> messages;
}
