import 'package:app/core/logging/homeowner_logger.dart';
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
    final startedAt = DateTime.now();
    HomeownerLogger.repositoryLoadStart(
      feature: 'projects',
      route: 'homeowner_projects',
      operation: 'loadProjects',
      uid: homeownerId,
      fields: <String, Object?>{
        'collection': 'bid_projects',
        'queryShape': 'homeownerId==$homeownerId',
      },
    );
    try {
      final snapshot = await _query(homeownerId).get();
      final projects = _mapDocs(snapshot.docs);
      HomeownerLogger.repositoryLoadSuccess(
        feature: 'projects',
        route: 'homeowner_projects',
        operation: 'loadProjects',
        uid: homeownerId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        fields: <String, Object?>{
          'collection': 'bid_projects',
          'queryShape': 'homeownerId==$homeownerId',
          'projectCount': projects.length,
        },
      );
      return projects;
    } catch (error, stackTrace) {
      HomeownerLogger.repositoryLoadError(
        feature: 'projects',
        route: 'homeowner_projects',
        operation: 'loadProjects',
        uid: homeownerId,
        durationMs: DateTime.now().difference(startedAt).inMilliseconds,
        error: error,
        stackTrace: stackTrace,
        fields: <String, Object?>{
          'collection': 'bid_projects',
          'queryShape': 'homeownerId==$homeownerId',
        },
      );
      rethrow;
    }
  }

  @override
  Stream<List<HomeownerProject>> watchProjects(String homeownerId) {
    HomeownerLogger.debug('firestore_stream_subscribe', <String, Object?>{
      'feature': 'projects',
      'route': 'homeowner_projects',
      'uid': homeownerId,
      'collection': 'bid_projects',
      'queryShape': 'homeownerId==$homeownerId',
      'operation': 'watchProjects',
    });
    return _query(homeownerId)
        .snapshots()
        .map((snapshot) {
          final projects = _mapDocs(snapshot.docs);
          HomeownerLogger.debug('firestore_stream_event', <String, Object?>{
            'feature': 'projects',
            'route': 'homeowner_projects',
            'uid': homeownerId,
            'collection': 'bid_projects',
            'queryShape': 'homeownerId==$homeownerId',
            'operation': 'watchProjects',
            'projectCount': projects.length,
          });
          return projects;
        })
        .handleError((Object error, StackTrace stackTrace) {
          HomeownerLogger.error(
            'firestore_stream_error',
            <String, Object?>{
              'feature': 'projects',
              'route': 'homeowner_projects',
              'uid': homeownerId,
              'collection': 'bid_projects',
              'queryShape': 'homeownerId==$homeownerId',
              'operation': 'watchProjects',
              'errorType': error.runtimeType.toString(),
            },
            error: error,
            stackTrace: stackTrace,
          );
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
