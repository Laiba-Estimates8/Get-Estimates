import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../domain/inquiry.dart';

class FirebaseInquiryRepository implements InquiryRepository {
  @override
  Stream<EstimationInquiry?> watch(String id) => FirebaseFirestore.instance
      .collection('leads')
      .doc(id)
      .snapshots()
      .map((snap) {
        final d = snap.data();
        if (d == null || d['sourceChannel'] != 'whatchimp') return null;
        return EstimationInquiry(
          stage: d['inquiryStage'] as String? ?? 'New Lead',
          service: d['service'] as String? ?? '',
          preferredTime: d['preferredTime'] as String? ?? '',
          appInstalled: d['appInstalled'] as String? ?? '',
          conversationId: d['conversationId'] as String? ?? '',
          assignedTo: d['assignedTo'] as String? ?? '',
          providerAssignee: d['providerAssignedTo'] as String? ?? '',
          photos: List<String>.from(d['referencePhotos'] as List? ?? []),
          visitAt: (d['visitAt'] as Timestamp?)?.toDate(),
        );
      });
  @override
  Future<void> update(String id, String stage, DateTime? visitAt) async {
    await FirebaseFunctions.instanceFor(
      region: 'us-central1',
    ).httpsCallable('updateWhatChimpLead').call({
      'leadId': id,
      'stage': stage,
      if (visitAt != null) 'visitAt': visitAt.millisecondsSinceEpoch,
    });
  }
}
