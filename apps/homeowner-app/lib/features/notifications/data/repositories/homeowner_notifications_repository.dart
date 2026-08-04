import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/features/notifications/domain/entities/homeowner_notification_item.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HomeownerNotificationsRepository {
  HomeownerNotificationsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<HomeownerNotificationItem>> watchNotifications(String userId) {
    HomeownerLogger.debug('firestore_stream_subscribe', <String, Object?>{
      'feature': 'notifications',
      'route': 'homeowner_notifications',
      'uid': userId,
      'collection': 'notifications',
      'queryShape': 'targetUserId==$userId',
      'operation': 'watchNotifications',
    });
    return _firestore
        .collection('notifications')
        .where('targetUserId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => _sortedAndDeduplicated(snapshot.docs))
        .map((items) {
          HomeownerLogger.debug('firestore_stream_event', <String, Object?>{
            'feature': 'notifications',
            'route': 'homeowner_notifications',
            'uid': userId,
            'collection': 'notifications',
            'queryShape': 'targetUserId==$userId',
            'operation': 'watchNotifications',
            'itemCount': items.length,
            'unreadCount': items.where((item) => !item.isRead).length,
          });
          return items;
        })
        .handleError((Object error, StackTrace stackTrace) {
          HomeownerLogger.error(
            'firestore_stream_error',
            <String, Object?>{
              'feature': 'notifications',
              'route': 'homeowner_notifications',
              'uid': userId,
              'collection': 'notifications',
              'queryShape': 'targetUserId==$userId',
              'operation': 'watchNotifications',
              'errorType': error.runtimeType.toString(),
            },
            error: error,
            stackTrace: stackTrace,
          );
        });
  }

  Future<List<HomeownerNotificationItem>> fetchNotifications(
    String userId,
  ) async {
    final startedAt = DateTime.now();
    HomeownerLogger.repositoryLoadStart(
      feature: 'notifications',
      route: 'homeowner_notifications',
      operation: 'fetchNotifications',
      uid: userId,
      fields: <String, Object?>{
        'collection': 'notifications',
        'queryShape': 'targetUserId==$userId',
      },
    );
    try {
      final snapshot = await _firestore
          .collection('notifications')
          .where('targetUserId', isEqualTo: userId)
          .get();
      final items = _sortedAndDeduplicated(snapshot.docs);
      HomeownerLogger.repositoryLoadSuccess(
        feature: 'notifications',
        route: 'homeowner_notifications',
        operation: 'fetchNotifications',
        uid: userId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        fields: <String, Object?>{
          'collection': 'notifications',
          'queryShape': 'targetUserId==$userId',
          'itemCount': items.length,
          'unreadCount': items.where((item) => !item.isRead).length,
        },
      );
      return items;
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryLoadError(
        feature: 'notifications',
        route: 'homeowner_notifications',
        operation: 'fetchNotifications',
        uid: userId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'notifications',
          'queryShape': 'targetUserId==$userId',
        },
      );
      rethrow;
    }
  }

  Future<void> markNotificationRead(String notificationId) async {
    final startedAt = DateTime.now();
    HomeownerLogger.repositoryWriteStart(
      feature: 'notifications',
      route: 'homeowner_notifications',
      operation: 'markNotificationRead',
      fields: <String, Object?>{
        'collection': 'notifications',
        'documentPath': 'notifications/$notificationId',
      },
    );
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': true,
      });
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'notifications',
        route: 'homeowner_notifications',
        operation: 'markNotificationRead',
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        fields: <String, Object?>{
          'collection': 'notifications',
          'documentPath': 'notifications/$notificationId',
        },
      );
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'notifications',
        route: 'homeowner_notifications',
        operation: 'markNotificationRead',
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'notifications',
          'documentPath': 'notifications/$notificationId',
        },
      );
      rethrow;
    }
  }

  Future<void> markAllRead(
    List<String> notificationIds, {
    String? userId,
  }) async {
    var idsToUpdate = notificationIds;
    final normalizedUserId = userId?.trim() ?? '';
    if (normalizedUserId.isNotEmpty) {
      final notificationSnapshot = await _firestore
          .collection('notifications')
          .where('targetUserId', isEqualTo: normalizedUserId)
          .get();
      idsToUpdate = notificationSnapshot.docs
          .where((document) => document.data()['isRead'] != true)
          .map((document) => document.id)
          .toList(growable: false);
    }
    if (idsToUpdate.isEmpty) return;
    final startedAt = DateTime.now();
    HomeownerLogger.repositoryWriteStart(
      feature: 'notifications',
      route: 'homeowner_notifications',
      operation: 'markAllRead',
      fields: <String, Object?>{
        'collection': 'notifications',
        'notificationCount': idsToUpdate.length,
      },
    );
    const chunkSize = 500;
    try {
      for (var index = 0; index < idsToUpdate.length; index += chunkSize) {
        final batch = _firestore.batch();
        final chunk = idsToUpdate.skip(index).take(chunkSize);
        for (final id in chunk) {
          batch.update(_firestore.collection('notifications').doc(id), {
            'isRead': true,
          });
        }
        await batch.commit();
      }
      HomeownerLogger.repositoryWriteSuccess(
        feature: 'notifications',
        route: 'homeowner_notifications',
        operation: 'markAllRead',
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        fields: <String, Object?>{
          'collection': 'notifications',
          'notificationCount': idsToUpdate.length,
        },
      );
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryWriteError(
        feature: 'notifications',
        route: 'homeowner_notifications',
        operation: 'markAllRead',
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'notifications',
          'notificationCount': idsToUpdate.length,
        },
      );
      rethrow;
    }
  }

  Future<String?> findSavedEstimateIdByTitle({
    required String userId,
    required String title,
  }) async {
    final normalizedTitle = title.trim();
    if (normalizedTitle.isEmpty) return null;

    final query = await _firestore
        .collection('saved_estimates')
        .where('userId', isEqualTo: userId)
        .limit(40)
        .get();
    for (final doc in query.docs) {
      final savedTitle = (doc.data()['title'] ?? '').toString().trim();
      if (savedTitle == normalizedTitle) {
        return doc.id;
      }
    }
    return null;
  }

  HomeownerNotificationItem _mapDoc(String id, Map<String, dynamic> data) {
    return HomeownerNotificationItem(
      id: id,
      title: (data['title'] ?? 'Notification').toString(),
      message: (data['message'] ?? data['body'] ?? '').toString(),
      type: (data['type'] ?? 'info').toString(),
      action: data['action']?.toString(),
      createdAt: _asDateTime(data['createdAt']),
      isRead: data['isRead'] == true,
      data: Map<String, dynamic>.from(data),
    );
  }

  List<HomeownerNotificationItem> _sortedAndDeduplicated(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final items = docs.map((doc) => _mapDoc(doc.id, doc.data())).toList();
    items.sort((a, b) {
      final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });

    final seenEstimateEvents = <String>{};
    return items
        .where((item) {
          final isEstimateSaved =
              item.action == 'estimate_saved' ||
              item.title.trim().toLowerCase() == 'estimate saved';
          if (!isEstimateSaved) return true;

          final savedEstimateId = (item.data['savedEstimateDocId'] ?? '')
              .toString()
              .trim();
          final designId = (item.data['designId'] ?? '').toString().trim();
          final eventKey = savedEstimateId.isNotEmpty
              ? savedEstimateId
              : designId;
          if (eventKey.isEmpty) return true;
          return seenEstimateEvents.add(eventKey);
        })
        .toList(growable: false);
  }

  DateTime? _asDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
