import 'package:app/features/projects/domain/entities/homeowner_project.dart';
import 'package:app/features/projects/domain/repositories/homeowner_projects_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreHomeownerProjectsRepository
    implements HomeownerProjectsRepository {
  FirestoreHomeownerProjectsRepository([FirebaseFirestore? firestore])
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static final FirestoreHomeownerProjectsRepository instance =
      FirestoreHomeownerProjectsRepository();

  final FirebaseFirestore _firestore;

  @override
  Future<List<HomeownerProject>> loadProjects(String homeownerId) async {
    final snapshot = await _query(homeownerId).get();
    return _mapDocs(snapshot.docs);
  }

  @override
  Stream<List<HomeownerProject>> watchProjects(String homeownerId) {
    return _query(homeownerId).snapshots().map((snapshot) {
      return _mapDocs(snapshot.docs);
    });
  }

  Query<Map<String, dynamic>> _query(String homeownerId) {
    return _firestore
        .collection('bid_projects')
        .where('homeownerId', isEqualTo: homeownerId);
  }

  List<HomeownerProject> _mapDocs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final projects = docs
        .map((doc) {
          final data = doc.data();
          final estimatedAmount = data['estimatedAmountByApp'];
          final bidCount = data['bidCount'];
          final createdAt = data['createdAt'];
          return HomeownerProject(
            id: doc.id,
            title: (data['projectTitle'] ?? 'Project').toString(),
            estimatedAmountPkr: estimatedAmount is num
                ? estimatedAmount.round()
                : 0,
            isOpen: _isListingOpen(data),
            bidCount: bidCount is num ? bidCount.round() : 0,
            createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
            rawData: data,
          );
        })
        .toList(growable: false);
    projects.sort((a, b) {
      final aDate = a.createdAt;
      final bDate = b.createdAt;
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });
    return projects;
  }

  bool _isListingOpen(Map<String, dynamic> data) {
    final winnerId = (data['winningBidId'] ?? '').toString().trim();
    if (winnerId.isNotEmpty) {
      return false;
    }
    final status = (data['status'] ?? '').toString().trim().toLowerCase();
    if (status == 'closed' || status == 'awarded' || status == 'completed') {
      return false;
    }
    final expiresAt = data['expiresAt'];
    if (expiresAt is Timestamp) {
      return expiresAt.toDate().isAfter(DateTime.now());
    }
    return true;
  }
}
