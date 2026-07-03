import 'dart:async';

import 'package:app/features/notifications/data/models/fabricator_notification_remote_model.dart';
import 'package:app/features/notifications/data/models/notifications_remote_snapshot.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationsRemoteDataSource {
  NotificationsRemoteDataSource(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Stream<NotificationsRemoteSnapshot> watchNotifications() {
    late final StreamController<NotificationsRemoteSnapshot> controller;
    StreamSubscription<User?>? authSubscription;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? userSubscription;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? targetSubscription;
    final mergedItems = <String, FabricatorNotificationRemoteModel>{};
    var activeUserId = '';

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

    void replaceItems(
      QuerySnapshot<Map<String, dynamic>> snapshot, {
      required bool usesTargetUserId,
    }) {
      final prefix = usesTargetUserId ? 'target' : 'user';
      mergedItems.removeWhere((key, _) => key.startsWith('$prefix:'));
      for (final doc in snapshot.docs) {
        mergedItems['$prefix:${doc.id}'] = _mapDoc(doc);
      }
      emitMerged();
    }

    Future<void> clearSubscriptions() async {
      await userSubscription?.cancel();
      await targetSubscription?.cancel();
      userSubscription = null;
      targetSubscription = null;
      mergedItems.clear();
      activeUserId = '';
    }

    void listenForUser(String userId) {
      userSubscription = _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .snapshots()
          .listen(
            (snapshot) => replaceItems(snapshot, usesTargetUserId: false),
            onError: controller.addError,
          );
      targetSubscription = _firestore
          .collection('notifications')
          .where('targetUserId', isEqualTo: userId)
          .snapshots()
          .listen(
            (snapshot) => replaceItems(snapshot, usesTargetUserId: true),
            onError: controller.addError,
          );
    }

    controller = StreamController<NotificationsRemoteSnapshot>.broadcast(
      onListen: () {
        authSubscription = _auth.authStateChanges().listen(
          (user) async {
            await clearSubscriptions();
            if (user == null) {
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
            listenForUser(user.uid);
          },
          onError: controller.addError,
        );
      },
      onCancel: () async {
        await authSubscription?.cancel();
        await clearSubscriptions();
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
    final createdAt = _parseDateTime(data['createdAt']);
    final isRead = data['isRead'] == true || data['read'] == true;
    return FabricatorNotificationRemoteModel(
      id: doc.id,
      title: title,
      body: body,
      type: type,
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
