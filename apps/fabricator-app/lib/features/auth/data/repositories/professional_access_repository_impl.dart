import 'package:app/features/auth/data/datasources/professional_access_local_datasource.dart';
import 'package:app/features/auth/data/datasources/professional_access_remote_datasource.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/repositories/professional_access_repository.dart';

class ProfessionalAccessRepositoryImpl implements ProfessionalAccessRepository {
  ProfessionalAccessRepositoryImpl(this._remote, this._local);

  final ProfessionalAccessRemoteDataSource _remote;
  final ProfessionalAccessLocalDataSource _local;

  @override
  Future<ProfessionalAccessSnapshot> loadAccess({
    required ProfessionalRole role,
    bool forceRefresh = false,
  }) async {
    final uid = _remote.currentUserId;
    if (uid == null || uid.isEmpty) {
      return const ProfessionalAccessSnapshot.guest();
    }
    final cached = await _local.load(uid: uid, role: role);
    if (!forceRefresh && cached != null) return cached.toEntity();
    try {
      final remote = await _remote.load(role);
      if (_remote.currentUserId != uid) {
        return const ProfessionalAccessSnapshot.guest();
      }
      await _local.save(role: role, model: remote);
      return remote.toEntity();
    } catch (_) {
      if (!forceRefresh && cached != null) return cached.toEntity();
      return ProfessionalAccessSnapshot(
        uid: uid,
        isAuthenticated: true,
        hasDesignerRole: false,
        fullName: '',
        city: '',
        verificationStatus: ProfessionalVerificationStatus.unknown,
        source: ProfessionalAccessSource.unavailable,
      );
    }
  }

  @override
  Future<void> completeIdentity({
    required ProfessionalRole role,
    required String fullName,
    required String city,
  }) async {
    await _remote.completeIdentity(role: role, fullName: fullName, city: city);
    final remote = await _remote.load(role);
    await _local.save(role: role, model: remote);
  }

  @override
  Future<void> clearActiveSession() => _local.clearLegacy();
}
