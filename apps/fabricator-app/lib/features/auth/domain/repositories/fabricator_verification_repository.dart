import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';

abstract class FabricatorVerificationRepository {
  Future<void> submitVerification(FabricatorVerificationSubmission submission);
}
