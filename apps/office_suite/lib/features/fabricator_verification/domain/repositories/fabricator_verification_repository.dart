import '../entities/fabricator_verification_record.dart';
import '../entities/reviewer_context.dart';

abstract class FabricatorVerificationRepository {
  Stream<List<FabricatorVerificationRecord>> watchFabricatorVerifications();

  Future<FabricatorVerificationRecord?> getFabricatorVerificationDetail(
    String uid,
  );

  Future<void> approveFabricator(String uid, ReviewerContext reviewerContext);

  Future<void> rejectFabricator(
    String uid,
    ReviewerContext reviewerContext, {
    String? reason,
  });

  Future<void> deleteFabricator(String uid);
}
