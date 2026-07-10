import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/models/vendor_model.dart';

class VendorsService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const _col = 'fabricators';
  static const _projectsSub = 'projects';

  // ── Fabricator streams & queries ─────────────────────────────────────────

  Stream<QuerySnapshot> getVendorsStream() =>
      _db.collection(_col).orderBy('createdAt', descending: true).snapshots();

  Future<List<FabricatorModel>> getVendors() async {
    final snap = await _db.collection(_col).get();
    return snap.docs.map(FabricatorModel.fromFirestore).toList();
  }

  Future<FabricatorModel?> getVendor(String id) async {
    final doc = await _db.collection(_col).doc(id).get();
    return doc.exists ? FabricatorModel.fromFirestore(doc) : null;
  }

  Future<String> createVendor(FabricatorModel fab) async {
    final ref = await _db.collection(_col).add(fab.toFirestore());
    return ref.id;
  }

  Future<void> updateVendor(String id, Map<String, dynamic> data) async {
    data['updatedAt'] = Timestamp.now();
    await _db.collection(_col).doc(id).update(data);
  }

  Future<void> verifyVendor(String id) => updateVendor(id, {
    'kycStatus': FabricatorKycStatus.approved,
    'verifiedAt': Timestamp.now(),
  });

  Future<void> rejectVendor(String id) =>
      updateVendor(id, {'kycStatus': FabricatorKycStatus.rejected});

  // ── Project sub-collection ────────────────────────────────────────────────

  Stream<QuerySnapshot> getProjectsStream(String fabricatorId) => _db
      .collection(_col)
      .doc(fabricatorId)
      .collection(_projectsSub)
      .orderBy('createdAt', descending: true)
      .snapshots();

  Future<String> addProject(
    String fabricatorId,
    FabricatorProjectModel project,
  ) async {
    final ref = await _db
        .collection(_col)
        .doc(fabricatorId)
        .collection(_projectsSub)
        .add(project.toFirestore());
    return ref.id;
  }

  Future<void> updateProject(
    String fabricatorId,
    String projectId,
    Map<String, dynamic> data,
  ) async {
    data['updatedAt'] = Timestamp.now();
    await _db
        .collection(_col)
        .doc(fabricatorId)
        .collection(_projectsSub)
        .doc(projectId)
        .update(data);
  }

  Future<void> deleteProject(String fabricatorId, String projectId) => _db
      .collection(_col)
      .doc(fabricatorId)
      .collection(_projectsSub)
      .doc(projectId)
      .delete();
}
