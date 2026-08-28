import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/repositories/professional_access_repository.dart';

class ResolveProfessionalAccessUseCase {
  const ResolveProfessionalAccessUseCase(this._repository);

  final ProfessionalAccessRepository _repository;

  Future<ProfessionalAccessResolution> call({
    required ProfessionalRole role,
    required ProfessionalAccessPolicy policy,
    bool forceRefresh = false,
  }) async {
    if (policy == ProfessionalAccessPolicy.public) {
      return const ProfessionalAccessResolution(
        snapshot: ProfessionalAccessSnapshot.guest(),
        decision: ProfessionalAccessDecision.granted,
      );
    }

    final snapshot = await _repository.loadAccess(
      role: role,
      forceRefresh: forceRefresh,
    );
    if (!snapshot.isAuthenticated) {
      return ProfessionalAccessResolution(
        snapshot: snapshot,
        decision: ProfessionalAccessDecision.loginRequired,
      );
    }
    if (snapshot.source == ProfessionalAccessSource.unavailable) {
      return ProfessionalAccessResolution(
        snapshot: snapshot,
        decision: ProfessionalAccessDecision.temporarilyUnavailable,
      );
    }
    if (!snapshot.hasRole(role)) {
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
