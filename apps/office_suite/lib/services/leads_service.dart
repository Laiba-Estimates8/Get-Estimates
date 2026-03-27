import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/models/lead_model.dart';

class LeadsService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const _col = 'leads';

  // ── Streams ──────────────────────────────────────────────────────────────

  /// All leads — no ordering so it works even without a createdAt field.
  Stream<QuerySnapshot> getAllLeadsStream() =>
      _db.collection(_col).snapshots();

  Stream<QuerySnapshot> getLeadsStream({String? assignedTo}) {
    if (assignedTo != null && assignedTo.isNotEmpty) {
      return _db
          .collection(_col)
          .where('assignedTo', isEqualTo: assignedTo)
          .snapshots();
    }
    return _db.collection(_col).snapshots();
  }

  Stream<QuerySnapshot> getLeadsByStatusStream(String status) =>
      _db
          .collection(_col)
          .where('status', isEqualTo: status)
          .snapshots();

  // ── Futures ───────────────────────────────────────────────────────────────

  Future<List<LeadModel>> getLeads({String? assignedTo}) async {
    Query q = _db.collection(_col);
    if (assignedTo != null && assignedTo.isNotEmpty) {
      q = q.where('assignedTo', isEqualTo: assignedTo);
    }
    final snap = await q.get();
    return snap.docs.map(LeadModel.fromFirestore).toList();
  }

  Future<LeadModel?> getLead(String id) async {
    final doc = await _db.collection(_col).doc(id).get();
    return doc.exists ? LeadModel.fromFirestore(doc) : null;
  }

  Future<String> createLead(LeadModel lead) async {
    final ref = await _db.collection(_col).add(lead.toFirestore());
    return ref.id;
  }

  Future<void> updateLead(String id, Map<String, dynamic> data) =>
      _db.collection(_col).doc(id).update(data);

  Future<void> assignLead(String id, String? userId) =>
      updateLead(id, {
        'assignedTo': userId,
        'status': userId != null ? LeadStatus.assigned : LeadStatus.newLead,
      });

  Future<void> updateStatus(String id, String status) =>
      updateLead(id, {'status': status});

  Future<void> updateLocation(
          String id, double latitude, double longitude) =>
      updateLead(id, {'latitude': latitude, 'longitude': longitude});

  Future<void> deleteLead(String id) =>
      _db.collection(_col).doc(id).delete();
}
