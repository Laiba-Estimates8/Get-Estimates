import 'package:app/features/auth/data/datasources/designer_access_local_datasource.dart';
import 'package:app/features/auth/data/datasources/designer_access_remote_datasource.dart';
import 'package:app/features/auth/data/models/professional_access_model.dart';
import 'package:app/features/auth/domain/entities/professional_access.dart';
import 'package:app/features/auth/domain/repositories/designer_access_repository.dart';

class DesignerAccessRepositoryImpl implements DesignerAccessRepository {
  DesignerAccessRepositoryImpl(this._remote, this._local);

  final DesignerAccessRemoteDataSource _remote;
  final DesignerAccessLocalDataSource _local;

  @override
  Future<ProfessionalAccessSnapshot> loadAccess({
    bool forceRefresh = false,
  }) async {
    final currentUserId = _remote.currentUserId;
    if (currentUserId == null) {
      return const ProfessionalAccessSnapshot.guest();
    }
    if (!forceRefresh) {
      final cached = await _local.load(currentUserId);
      if (cached?.uid == currentUserId) return cached!.toEntity();
    }
    try {
      final remote = await _remote.load();
      if (_remote.currentUserId != currentUserId) {
        return const ProfessionalAccessSnapshot.guest();
      }
      await _local.save(remote);
      return remote.toEntity();
    } catch (_) {
      final cached = await _local.load(currentUserId);
      if (!forceRefresh && cached?.uid == currentUserId) {
        return cached!.toEntity();
      }
      rethrow;
    }
  }

  @override
  Future<void> completeIdentity({
    required String fullName,
    required String city,
  }) async {
    await _remote.completeIdentity(fullName: fullName, city: city);
    final refreshed = await _remote.load();
    await _local.save(
      ProfessionalAccessModel(
        uid: refreshed.uid,
        isAuthenticated: refreshed.isAuthenticated,
        hasDesignerRole: true,
        fullName: fullName,
        city: city,
        verificationStatus: refreshed.verificationStatus,
      ),
    );
  }
}
