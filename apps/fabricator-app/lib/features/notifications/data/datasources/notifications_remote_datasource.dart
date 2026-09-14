import 'dart:async';

import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/features/notifications/data/models/fabricator_notification_remote_model.dart';
import 'package:app/features/notifications/data/models/notifications_remote_snapshot.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationsRemoteDataSource {
  NotificationsRemoteDataSource(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  String? get currentUserId => _auth.currentUser?.uid;

  Future<void> markRead(String id) async {
    final uid = currentUserId;
    if (uid == null) throw FirebaseAuthException(code: 'requires-sign-in');
    final ref = _firestore.collection('notifications').doc(id);
    final snapshot = await ref.get();
    if (snapshot.data()?['targetUserId'] != uid || currentUserId != uid) {
      throw FirebaseAuthException(code: 'permission-denied');
    }
    await ref.update({'isRead': true});
  }

  String _traceId(String operation) {
    return FabricatorLogger.traceId('notifications.$operation');
  }

  Map<String, Object?> _firestoreLogFields({
    required String traceId,
    required String operation,
    String collection = 'notifications',
    String queryShape = '',
    List<String> filters = const [],
    List<String> orderBy = const [],
    int? limit,
    String uid = '',
    String route = '',
    int? durationMs,
    int? resultCount,
    int? unreadCount,
    List<String> types = const [],
    String outcome = '',
  }) {
    return {
      'feature': 'notifications',
      'operation': operation,
      'collection': collection,
      'queryShape': queryShape,
      'filters': filters,
      'orderBy': orderBy,
      'limit': limit,
      'uid': uid,
      'city': '',
      'route': route,
      'traceId': traceId,
      'durationMs': ?durationMs,
      'resultCount': ?resultCount,
      'unreadCount': ?unreadCount,
      if (types.isNotEmpty) 'types': types,
      if (outcome.isNotEmpty) 'outcome': outcome,
    };
  }

  void _logFirestoreEvent(
    String eventName,
    Map<String, Object?> fields, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final payload = <String, Object?>{
      ...fields,
      if (error != null) 'error': error.toString(),
      if (stackTrace != null) 'stackTrace': stackTrace.toString(),
    };
    if (eventName.endsWith('_error')) {
      FabricatorLogger.error(eventName, payload);
      return;
    }
    FabricatorLogger.info(eventName, payload);
  }

  Stream<NotificationsRemoteSnapshot> watchNotifications() {
    late final StreamController<NotificationsRemoteSnapshot> controller;
    StreamSubscription<User?>? authSubscription;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? targetSubscription;
    final mergedItems = <String, FabricatorNotificationRemoteModel>{};
    var activeUserId = '';
    var activeTraceId = '';
    var activeStopwatch = Stopwatch();
    var generation = 0;
    var listening = false;

    List<String> currentTypes() {
      final types = mergedItems.values.map((item) => item.type).toSet().toList()
        ..sort();
      return types;
    }

    int unreadCount() {
      return mergedItems.values.where((item) => !item.isRead).length;
    }

    void emitMerged() {
      final items = mergedItems.values.toList()
        ..sort((a, b) {
          final left = a.createdAt?.millisecondsSinceEpoch ?? 0;
          final right = b.createdAt?.millisecondsSinceEpoch ?? 0;
          return right.compareTo(left);
        });
      if (!controller.isClosed) {
        controller.add(
          NotificationsRemoteSnapshot(
            currentUserId: activeUserId,
            items: items,
          ),
        );
      }
    }

    void replaceItems(QuerySnapshot<Map<String, dynamic>> snapshot) {
      mergedItems.clear();
      for (final doc in snapshot.docs) {
        mergedItems[doc.id] = _mapDoc(doc);
      }
      _logFirestoreEvent(
        mergedItems.isEmpty
            ? 'firestore_query_empty'
            : 'firestore_query_success',
        _firestoreLogFields(
          traceId: activeTraceId,
          operation: 'watch_notifications',
          queryShape: 'notifications.where(targetUserId).snapshots',
          filters: <String>['targetUserId == $activeUserId'],
          uid: activeUserId,
          durationMs: activeStopwatch.elapsedMilliseconds,
          resultCount: mergedItems.length,
          unreadCount: unreadCount(),
          types: currentTypes(),
        ),
      );
      emitMerged();
    }

    void listenForUser(String userId, int session) {
      targetSubscription = _firestore
          .collection('notifications')
          .where('targetUserId', isEqualTo: userId)
          .snapshots()
          .listen(
            (snapshot) {
              if (listening && session == generation) replaceItems(snapshot);
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!listening || session != generation) return;
              _logFirestoreEvent(
                'firestore_query_error',
                _firestoreLogFields(
                  traceId: activeTraceId,
                  operation: 'watch_notifications',
                  queryShape: 'notifications.where(targetUserId).snapshots',
                  filters: <String>['targetUserId == $userId'],
                  uid: userId,
                  durationMs: activeStopwatch.elapsedMilliseconds,
                ),
                error: error,
                stackTrace: stackTrace,
              );
              if (!controller.isClosed) controller.addError(error, stackTrace);
            },
          );
    }

    controller = StreamController<NotificationsRemoteSnapshot>.broadcast(
      onListen: () {
        listening = true;
        authSubscription = _auth.authStateChanges().listen(
          (user) async {
            final session = ++generation;
            final previous = targetSubscription;
            targetSubscription = null;
            mergedItems.clear();
            activeUserId = user?.uid ?? '';
            emitMerged();
            await previous?.cancel();
            if (!listening || session != generation) return;
            if (user == null) {
              final traceId = _traceId('watch_notifications_signed_out');
              _logFirestoreEvent(
                'firestore_query_empty',
                _firestoreLogFields(
                  traceId: traceId,
                  operation: 'watch_notifications',
                  outcome: 'requires_sign_in',
                  resultCount: 0,
                ),
              );
              if (!controller.isClosed) {
                controller.add(
                  const NotificationsRemoteSnapshot(
                    currentUserId: '',
                    items: [],
                  ),
                );
              }
              return;
            }
            activeUserId = user.uid;
            activeTraceId = _traceId('watch_notifications');
            activeStopwatch = Stopwatch()..start();
            _logFirestoreEvent(
              'firestore_query_start',
              _firestoreLogFields(
                traceId: activeTraceId,
                operation: 'watch_notifications',
                queryShape: 'notifications.where(targetUserId).snapshots',
                filters: <String>['targetUserId == ${user.uid}'],
                uid: user.uid,
              ),
            );
            listenForUser(user.uid, session);
          },
          onError: (Object error, StackTrace stackTrace) {
            final traceId = _traceId('watch_notifications_auth_state');
            _logFirestoreEvent(
              'firestore_query_error',
              _firestoreLogFields(
                traceId: traceId,
                operation: 'watch_notifications_auth_state',
                collection: 'authStateChanges',
                uid: activeUserId,
              ),
              error: error,
              stackTrace: stackTrace,
            );
            if (listening && !controller.isClosed) {
              controller.addError(error, stackTrace);
            }
          },
        );
      },
      onCancel: () async {
        listening = false;
        generation++;
        final previousAuth = authSubscription;
        final previousTarget = targetSubscription;
        authSubscription = null;
        targetSubscription = null;
        mergedItems.clear();
        activeUserId = '';
        await previousAuth?.cancel();
        await previousTarget?.cancel();
      },
    );

    return controller.stream;
  }

  FabricatorNotificationRemoteModel _mapDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final title = _firstNonEmpty(data['title'], data['body'], 'Notification');
    final body = _firstNonEmpty(data['body'], data['message'], title);
    final type = data['type']?.toString().trim() ?? 'general';
    final action = data['action']?.toString().trim() ?? '';
    final storyId = data['storyId']?.toString().trim() ?? '';
    final ownerId = data['ownerId']?.toString().trim() ?? '';
    final createdAt = _parseDateTime(data['createdAt']);
    final isRead = data['isRead'] == true || data['read'] == true;
    return FabricatorNotificationRemoteModel(
      navigationData: {
        for (final key in [
          'action',
          'route',
          'deepLink',
          'storyId',
          'ownerId',
          'inquiryId',
          'bidProjectId',
          'vendorId',
          'peerTitle',
          'productId',
          'designId',
        ])
          key: '${data[key] ?? ''}',
      },
      id: doc.id,
      title: title,
      body: body,
      type: type,
      action: action,
      storyId: storyId,
      ownerId: ownerId,
      createdAt: createdAt,
      isRead: isRead,
    );
  }

  DateTime? _parseDateTime(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return null;
  }

  String _firstNonEmpty(Object? first, [Object? second, Object? third]) {
    for (final candidate in [first, second, third]) {
      final value = candidate?.toString().trim() ?? '';
      if (value.isNotEmpty) {
        return value;
      }
    }
    return '';
  }
}
