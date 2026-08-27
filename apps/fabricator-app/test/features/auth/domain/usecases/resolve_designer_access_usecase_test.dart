import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/repositories/designer_access_repository.dart';
import 'package:app/features/auth/domain/usecases/resolve_designer_access_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ResolveDesignerAccessUseCase', () {
    test('public destinations are always granted', () async {
      final useCase = ResolveDesignerAccessUseCase(
        _FakeDesignerAccessRepository(const ProfessionalAccessSnapshot.guest()),
      );

      final result = await useCase(ProfessionalAccessPolicy.public);

      expect(result.decision, ProfessionalAccessDecision.granted);
    });

    test('signed-out protected destination requires login', () async {
      final useCase = ResolveDesignerAccessUseCase(
        _FakeDesignerAccessRepository(const ProfessionalAccessSnapshot.guest()),
      );

      final result = await useCase(ProfessionalAccessPolicy.verifiedOnly);

      expect(result.decision, ProfessionalAccessDecision.loginRequired);
    });

    test('authenticated non-Designer returns to role selection', () async {
      final useCase = ResolveDesignerAccessUseCase(
        _FakeDesignerAccessRepository(_snapshot(hasDesignerRole: false)),
      );

      final result = await useCase(ProfessionalAccessPolicy.profileView);

      expect(result.decision, ProfessionalAccessDecision.roleSelectionRequired);
    });

    test('missing name or city requires profile completion first', () async {
      final useCase = ResolveDesignerAccessUseCase(
        _FakeDesignerAccessRepository(_snapshot(city: '')),
      );

      final result = await useCase(ProfessionalAccessPolicy.verifiedOnly);

      expect(
        result.decision,
        ProfessionalAccessDecision.profileCompletionRequired,
      );
    });

    test('profile and support remain available before approval', () async {
      final repository = _FakeDesignerAccessRepository(_snapshot());
      final useCase = ResolveDesignerAccessUseCase(repository);

      final profile = await useCase(ProfessionalAccessPolicy.profileView);
      final support = await useCase(ProfessionalAccessPolicy.authenticatedOnly);

      expect(profile.decision, ProfessionalAccessDecision.granted);
      expect(support.decision, ProfessionalAccessDecision.granted);
    });

    test('verified-only destinations map every verification status', () async {
      final expected =
          <ProfessionalVerificationStatus, ProfessionalAccessDecision>{
            ProfessionalVerificationStatus.notSubmitted:
                ProfessionalAccessDecision.verificationRequired,
            ProfessionalVerificationStatus.pending:
                ProfessionalAccessDecision.approvalPending,
            ProfessionalVerificationStatus.rejected:
                ProfessionalAccessDecision.approvalRejected,
            ProfessionalVerificationStatus.approved:
                ProfessionalAccessDecision.granted,
          };

      for (final entry in expected.entries) {
        final useCase = ResolveDesignerAccessUseCase(
          _FakeDesignerAccessRepository(
            _snapshot(verificationStatus: entry.key),
          ),
        );
        final result = await useCase(ProfessionalAccessPolicy.verifiedOnly);
        expect(result.decision, entry.value, reason: entry.key.name);
      }
    });
  });
}

ProfessionalAccessSnapshot _snapshot({
  String uid = 'designer-1',
  bool hasDesignerRole = true,
  String fullName = 'Uzair Ahmed',
  String city = 'Lahore',
  ProfessionalVerificationStatus verificationStatus =
      ProfessionalVerificationStatus.notSubmitted,
}) {
  return ProfessionalAccessSnapshot(
    uid: uid,
    isAuthenticated: true,
    hasDesignerRole: hasDesignerRole,
    fullName: fullName,
    city: city,
    verificationStatus: verificationStatus,
  );
}

class _FakeDesignerAccessRepository implements DesignerAccessRepository {
  _FakeDesignerAccessRepository(this.snapshot);

  ProfessionalAccessSnapshot snapshot;

  @override
  Future<ProfessionalAccessSnapshot> loadAccess({
    bool forceRefresh = false,
  }) async => snapshot;

  @override
  Future<void> completeIdentity({
    required String fullName,
    required String city,
  }) async {
    snapshot = ProfessionalAccessSnapshot(
      uid: snapshot.uid,
      isAuthenticated: snapshot.isAuthenticated,
      hasDesignerRole: snapshot.hasDesignerRole,
      fullName: fullName,
      city: city,
      verificationStatus: snapshot.verificationStatus,
    );
  }
}
