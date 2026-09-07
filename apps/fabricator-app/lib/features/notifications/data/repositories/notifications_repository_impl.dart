import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/notifications/data/datasources/notifications_local_datasource.dart';
import 'package:app/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:app/features/notifications/data/mappers/fabricator_notifications_mapper.dart';
import 'package:app/features/notifications/domain/entities/notifications_snapshot.dart';
import 'package:app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl(this._remoteDataSource, this._localDataSource);

  final NotificationsRemoteDataSource _remoteDataSource;
  final NotificationsLocalDataSource _localDataSource;

  @override
  Stream<Result<NotificationsSnapshot>> watchNotifications() async* {
    final cached = _localDataSource.loadSnapshot();
    if (cached != null &&
        cached.currentUserId == _remoteDataSource.currentUserId) {
      yield Success(cached);
    }

    try {
      await for (final remoteSnapshot
          in _remoteDataSource.watchNotifications()) {
        final snapshot = remoteSnapshot.currentUserId.isEmpty
            ? const NotificationsSnapshot.requiresSignIn()
            : NotificationsSnapshot(
                availability: NotificationsAvailability.available,
                currentUserId: remoteSnapshot.currentUserId,
                items: remoteSnapshot.items
                    .map((model) => model.toEntity())
                    .toList(),
              );
        if (snapshot.availability == NotificationsAvailability.requiresSignIn) {
          await _localDataSource.clear();
        } else {
          await _localDataSource.saveSnapshot(snapshot);
        }
        yield Success(snapshot);
      }
    } catch (error) {
      yield ResultFailure(_mapFailure(error));
    }
  }

  Failure _mapFailure(Object error) {
    if (error is FirebaseAuthException) {
      return AuthFailure(error.message ?? 'Sign in again to continue.');
    }
    if (error is FirebaseException) {
      return PersistenceFailure(
        error.message ?? 'Could not load notifications right now.',
      );
    }
    return const UnknownFailure('Could not load notifications right now.');
  }

  @override
  Future<Result<void>> markRead(String id) async {
    try {
      await _remoteDataSource.markRead(id);
      return const Success(null);
    } catch (error) {
      return ResultFailure(_mapFailure(error));
    }
  }
}
