import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/models/vetting_request_model.dart';

class VettingRequestsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'vetting_requests';

  Stream<QuerySnapshot> getVettingRequestsStream({String? assignedTo}) {
    if (assignedTo != null && assignedTo.isNotEmpty) {
      return _firestore
          .collection(_collection)
          .where('assignedTo', isEqualTo: assignedTo)
          .snapshots();
    }
    return _firestore.collection(_collection).snapshots();
  }

  Future<List<VettingRequestModel>> getVettingRequests({
    String? assignedTo,
  }) async {
    Query query = _firestore.collection(_collection);
    if (assignedTo != null && assignedTo.isNotEmpty) {
      query = query.where('assignedTo', isEqualTo: assignedTo);
    }
    final snapshot = await query.get();
    return snapshot.docs
        .map((d) => VettingRequestModel.fromFirestore(d))
        .toList();
  }

  Future<String> createVettingRequest(VettingRequestModel req) async {
    final doc = await _firestore.collection(_collection).add(req.toFirestore());
    return doc.id;
  }

  Future<void> updateVettingRequest(
    String id,
    Map<String, dynamic> data,
  ) async {
    await _firestore.collection(_collection).doc(id).update(data);
  }

  Future<void> assignVettingRequest(
    String id,
    String userId,
    String email,
  ) async {
    await updateVettingRequest(id, {
      'assignedTo': userId,
      'assignedToEmail': email,
      'status': 'In Progress',
    });
  }

  Future<void> completeVettingRequest(String id) async {
    await updateVettingRequest(id, {
      'status': 'Completed',
      'completedAt': Timestamp.now(),
    });
  }
}
