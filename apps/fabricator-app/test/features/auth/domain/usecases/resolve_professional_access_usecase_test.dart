import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/repositories/professional_access_repository.dart';
import 'package:app/features/auth/domain/usecases/resolve_professional_access_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ResolveProfessionalAccessUseCase', () {
    test('grants the selected membership for a multi-role account', () async {
      final useCase = ResolveProfessionalAccessUseCase(
        _Repository(
          _snapshot(
            roles: const {
              ProfessionalRole.fabricator,
              ProfessionalRole.designer,
            },
            primaryRole: ProfessionalRole.fabricator,
          ),
        ),
      );

      final result = await useCase(
        role: ProfessionalRole.designer,
        policy: ProfessionalAccessPolicy.verifiedOnly,
      );

      expect(result.decision, ProfessionalAccessDecision.granted);
    });

    test('requires profile completion before authenticated actions', () async {
      final useCase = ResolveProfessionalAccessUseCase(
        _Repository(_snapshot(city: '')),
      );

      final result = await useCase(
        role: ProfessionalRole.designer,
        policy: ProfessionalAccessPolicy.authenticatedOnly,
      );

      expect(
        result.decision,
        ProfessionalAccessDecision.profileCompletionRequired,
      );
    });

    test('does not reinterpret unavailable access as logged out', () async {
      final useCase = ResolveProfessionalAccessUseCase(
        _Repository(
          _snapshot(
            source: ProfessionalAccessSource.unavailable,
            status: ProfessionalVerificationStatus.unknown,
          ),
        ),
      );

      final result = await useCase(
        role: ProfessionalRole.designer,
        policy: ProfessionalAccessPolicy.verifiedOnly,
      );

      expect(
        result.decision,
        ProfessionalAccessDecision.temporarilyUnavailable,
      );
    });

    test('maps verification states only for verified destinations', () async {
      final repository = _Repository(
        _snapshot(status: ProfessionalVerificationStatus.pending),
      );
      final useCase = ResolveProfessionalAccessUseCase(repository);

      final support = await useCase(
        role: ProfessionalRole.designer,
        policy: ProfessionalAccessPolicy.authenticatedOnly,
      );
      final projects = await useCase(
        role: ProfessionalRole.designer,
        policy: ProfessionalAccessPolicy.verifiedOnly,
      );

      expect(support.decision, ProfessionalAccessDecision.granted);
      expect(projects.decision, ProfessionalAccessDecision.approvalPending);
    });
  });
}

ProfessionalAccessSnapshot _snapshot({
  Set<ProfessionalRole> roles = const {ProfessionalRole.designer},
  ProfessionalRole? primaryRole = ProfessionalRole.designer,
  String city = 'Lahore',
  ProfessionalVerificationStatus status =
      ProfessionalVerificationStatus.approved,
  ProfessionalAccessSource source = ProfessionalAccessSource.remote,
}) {
  return ProfessionalAccessSnapshot(
    uid: 'designer-a',
    isAuthenticated: true,
    hasDesignerRole: roles.contains(ProfessionalRole.designer),
    fullName: 'Designer A',
    city: city,
    verificationStatus: status,
    availableRoles: roles,
    primaryRole: primaryRole,
    source: source,
  );
}

class _Repository implements ProfessionalAccessRepository {
  _Repository(this.snapshot);

  final ProfessionalAccessSnapshot snapshot;

  @override
  Future<ProfessionalAccessSnapshot> loadAccess({
    required ProfessionalRole role,
    bool forceRefresh = false,
  }) async => snapshot;

  @override
  Future<void> completeIdentity({
    required ProfessionalRole role,
    required String fullName,
    required String city,
  }) async {}

  @override
  Future<void> clearActiveSession() async {}
}
