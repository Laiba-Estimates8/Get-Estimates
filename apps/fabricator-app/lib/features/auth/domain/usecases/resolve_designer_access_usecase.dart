import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/repositories/designer_access_repository.dart';

class ResolveDesignerAccessUseCase {
  const ResolveDesignerAccessUseCase(this._repository);

  final DesignerAccessRepository _repository;

  Future<ProfessionalAccessResolution> call(
    ProfessionalAccessPolicy policy, {
    bool forceRefresh = false,
  }) async {
    if (policy == ProfessionalAccessPolicy.public) {
      return const ProfessionalAccessResolution(
        snapshot: ProfessionalAccessSnapshot.guest(),
        decision: ProfessionalAccessDecision.granted,
      );
    }

    final snapshot = await _repository.loadAccess(forceRefresh: forceRefresh);
    if (!snapshot.isAuthenticated) {
      return ProfessionalAccessResolution(
        snapshot: snapshot,
        decision: ProfessionalAccessDecision.loginRequired,
      );
    }
    if (!snapshot.hasDesignerRole) {
      return ProfessionalAccessResolution(
        snapshot: snapshot,
        decision: ProfessionalAccessDecision.roleSelectionRequired,
      );
    }
    if (!snapshot.hasCompleteIdentity) {
      return ProfessionalAccessResolution(
        snapshot: snapshot,
        decision: ProfessionalAccessDecision.profileCompletionRequired,
      );
    }
    if (policy == ProfessionalAccessPolicy.authenticatedOnly ||
        policy == ProfessionalAccessPolicy.profileView) {
      return ProfessionalAccessResolution(
        snapshot: snapshot,
        decision: ProfessionalAccessDecision.granted,
      );
    }

    final decision = switch (snapshot.verificationStatus) {
      ProfessionalVerificationStatus.approved =>
        ProfessionalAccessDecision.granted,
      ProfessionalVerificationStatus.pending =>
        ProfessionalAccessDecision.approvalPending,
      ProfessionalVerificationStatus.rejected =>
        ProfessionalAccessDecision.approvalRejected,
      ProfessionalVerificationStatus.notSubmitted =>
        ProfessionalAccessDecision.verificationRequired,
      ProfessionalVerificationStatus.unknown =>
        ProfessionalAccessDecision.temporarilyUnavailable,
    };
    return ProfessionalAccessResolution(snapshot: snapshot, decision: decision);
  }
}
