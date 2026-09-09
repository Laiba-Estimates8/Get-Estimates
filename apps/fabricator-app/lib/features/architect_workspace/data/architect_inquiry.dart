import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import '../domain/architect_inquiry.dart';
export '../domain/architect_inquiry.dart';

ArchitectInquiry inquiryFromSnapshot(
  DocumentSnapshot<Map<String, dynamic>> snapshot,
) {
  final data = snapshot.data() ?? const <String, dynamic>{};
  final timestamp = data['createdAt'];
  final lastMessageTimestamp = data['lastMessageAt'];
  return ArchitectInquiry(
    id: snapshot.id,
    homeownerName: (data['homeownerName'] as String?)?.trim().isNotEmpty == true
        ? data['homeownerName'] as String
        : 'Homeowner',
    projectTitle: (data['projectTitle'] as String?)?.trim().isNotEmpty == true
        ? data['projectTitle'] as String
        : 'New project inquiry',
    projectType: data['projectType'] as String? ?? 'Architecture',
    location: data['location'] as String? ?? '',
    status: data['status'] as String? ?? 'new',
    description: data['description'] as String? ?? '',
    homeownerUid: data['homeownerUid'] as String? ?? '',
    architectUid: data['architectUid'] as String? ?? '',
    architectUnread: data['architectUnread'] == true,
    areaSqFt: (data['areaSqFt'] as num?)?.toInt(),
    createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    lastMessageAt: lastMessageTimestamp is Timestamp
        ? lastMessageTimestamp.toDate()
        : null,
  );
}

class ArchitectInquiryRepository implements DesignerInquiriesRepository {
  ArchitectInquiryRepository._();

  static final instance = ArchitectInquiryRepository._();

  @override
  Stream<List<ArchitectInquiry>> watchCurrentInquiries() {
    late StreamController<List<ArchitectInquiry>> controller;
    StreamSubscription<User?>? authSub;
    StreamSubscription<List<ArchitectInquiry>>? rowsSub;
    var generation = 0;
    controller = StreamController(
      onListen: () {
        authSub = FirebaseAuth.instance.authStateChanges().listen((user) async {
          final current = ++generation;
          await rowsSub?.cancel();
          if (current != generation || controller.isClosed) return;
          controller.add(const []);
          if (user == null) return;
          rowsSub = watchArchitectInquiries(user.uid).listen(
            (rows) {
              if (current == generation && !controller.isClosed) {
                controller.add(rows);
              }
            },
            onError: (Object error, StackTrace stack) {
              if (current == generation && !controller.isClosed) {
                controller.addError(error, stack);
              }
            },
          );
        }, onError: controller.addError);
      },
      onCancel: () async {
        generation++;
        await authSub?.cancel();
        await rowsSub?.cancel();
      },
    );
    return controller.stream;
  }

  Stream<List<ArchitectInquiry>> watchArchitectInquiries(String uid) {
    if (uid.trim().isEmpty) return Stream.value(const []);
    return FirebaseFirestore.instance
        .collection('architect_inquiries')
        .where('architectUid', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
          final inquiries = snapshot.docs.map(inquiryFromSnapshot).toList();
          inquiries.sort((a, b) {
            final left =
                a.lastMessageAt ??
                a.createdAt ??
                DateTime.fromMillisecondsSinceEpoch(0);
            final right =
                b.lastMessageAt ??
                b.createdAt ??
                DateTime.fromMillisecondsSinceEpoch(0);
            return right.compareTo(left);
          });
          return inquiries;
        });
  }

  Future<void> updateStatus({
    required String inquiryId,
    required String status,
  }) {
    return FirebaseFirestore.instance
        .collection('architect_inquiries')
        .doc(inquiryId)
        .update({'status': status, 'updatedAt': FieldValue.serverTimestamp()});
  }
}
