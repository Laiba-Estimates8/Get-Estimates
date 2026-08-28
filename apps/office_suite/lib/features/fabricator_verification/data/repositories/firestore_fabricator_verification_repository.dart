import '../../domain/entities/fabricator_verification_record.dart';
import '../../domain/entities/reviewer_context.dart';
import '../../domain/repositories/fabricator_verification_repository.dart';
import '../datasources/fabricator_verification_remote_data_source.dart';

class FirestoreFabricatorVerificationRepository
    implements FabricatorVerificationRepository {
  FirestoreFabricatorVerificationRepository(this._remoteDataSource);

  final FabricatorVerificationRemoteDataSource _remoteDataSource;

  @override
  Stream<List<FabricatorVerificationRecord>> watchFabricatorVerifications() {
    return _remoteDataSource.watchFabricatorVerifications().map(
      (records) => records.map((record) => record.toEntity()).toList(),
    );
  }

  @override
  Future<FabricatorVerificationRecord?> getFabricatorVerificationDetail(
    String uid,
  ) async {
    final record = await _remoteDataSource.getFabricatorVerificationDetail(uid);
    return record?.toEntity();
  }

  @override
  Future<void> approveFabricator(String uid, ReviewerContext reviewerContext) {
    return _remoteDataSource.approveFabricator(
      uid: uid,
      reviewerUid: reviewerContext.uid,
      reviewerName: reviewerContext.name,
      reviewerRole: reviewerContext.role,
    );
  }

  @override
  Future<void> rejectFabricator(
    String uid,
    ReviewerContext reviewerContext, {
    String? reason,
  }) {
    return _remoteDataSource.rejectFabricator(
      uid: uid,
      reviewerUid: reviewerContext.uid,
      reviewerName: reviewerContext.name,
      reviewerRole: reviewerContext.role,
      reason: reason,
    );
  }

  @override
  Future<void> deleteFabricator(String uid) {
    return _remoteDataSource.deleteFabricator(uid: uid);
  }
}
