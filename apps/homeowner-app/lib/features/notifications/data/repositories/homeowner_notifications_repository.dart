import 'package:app/features/notifications/domain/entities/homeowner_notification_item.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HomeownerNotificationsRepository {
  HomeownerNotificationsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<HomeownerNotificationItem>> watchNotifications(String userId) {
    return _firestore
        .collection('notifications')
        .where('targetUserId', isEqualTo: userId)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => _mapDoc(doc.id, doc.data()))
                  .toList(growable: false)
                ..sort((a, b) {
                  final aTime =
                      a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                  final bTime =
                      b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                  return bTime.compareTo(aTime);
                }),
        );
  }

  Future<List<HomeownerNotificationItem>> fetchNotifications(
    String userId,
  ) async {
    final snapshot = await _firestore
        .collection('notifications')
        .where('targetUserId', isEqualTo: userId)
        .get();
    final items =
        snapshot.docs
            .map((doc) => _mapDoc(doc.id, doc.data()))
            .toList(growable: false)
          ..sort((a, b) {
            final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
    return items;
  }

  Future<void> markNotificationRead(String notificationId) {
    return _firestore.collection('notifications').doc(notificationId).update({
      'isRead': true,
    });
  }

  Future<void> markAllRead(List<String> notificationIds) async {
    if (notificationIds.isEmpty) return;
    const chunkSize = 500;
    for (var index = 0; index < notificationIds.length; index += chunkSize) {
      final batch = _firestore.batch();
      final chunk = notificationIds.skip(index).take(chunkSize);
      for (final id in chunk) {
        batch.update(_firestore.collection('notifications').doc(id), {
          'isRead': true,
        });
      }
      await batch.commit();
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

  DateTime? _asDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
