import 'package:app/core/errors/failures.dart';
import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/shell/data/datasources/shell_local_datasource.dart';
import 'package:app/features/shell/data/datasources/shell_remote_datasource.dart';
import 'package:app/features/shell/data/mappers/fabricator_shell_mapper.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_snapshot.dart';
import 'package:app/features/shell/domain/repositories/fabricator_shell_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FabricatorShellRepositoryImpl implements FabricatorShellRepository {
  FabricatorShellRepositoryImpl(this._remoteDataSource, this._localDataSource);

  final ShellRemoteDataSource _remoteDataSource;
  final ShellLocalDataSource _localDataSource;

  @override
  Stream<Result<FabricatorShellSnapshot>> watchShellSnapshot() async* {
    final traceId = FabricatorLogger.ensureTraceId('shell');
    FabricatorLogger.info('repository_watch_start', <String, Object?>{
      'traceId': traceId,
      'feature': 'shell',
      'repository': 'FabricatorShellRepository',
      'operation': 'watchShellSnapshot',
    });
    final cached = _localDataSource.loadSnapshot();
    if (cached != null) {
      FabricatorLogger.info('repository_watch_result', <String, Object?>{
        'traceId': traceId,
        'feature': 'shell',
        'repository': 'FabricatorShellRepository',
        'operation': 'watchShellSnapshot',
        'source': 'cache',
        'availability': cached.availability.name,
      });
      yield Success(cached);
    }

    try {
      await for (final model in _remoteDataSource.watchShellSnapshot()) {
        final snapshot = model.toEntity();
        if (snapshot.availability == FabricatorShellAvailability.signedOut) {
          await _localDataSource.clear();
        } else {
          await _localDataSource.saveSnapshot(snapshot);
        }
        FabricatorLogger.info('repository_watch_result', <String, Object?>{
          'traceId': traceId,
          'feature': 'shell',
          'repository': 'FabricatorShellRepository',
          'operation': 'watchShellSnapshot',
          'source': 'remote',
          'availability': snapshot.availability.name,
          'hasUserId': snapshot.currentUserId.isNotEmpty,
        });
        yield Success(snapshot);
      }
    } catch (error) {
      FabricatorLogger.error('repository_watch_error', <String, Object?>{
        'traceId': traceId,
        'feature': 'shell',
        'repository': 'FabricatorShellRepository',
        'operation': 'watchShellSnapshot',
        'errorType': error.runtimeType.toString(),
        'error': error.toString(),
      });
      yield ResultFailure(_mapFailure(error));
    }
  }

  Failure _mapFailure(Object error) {
    if (error is FirebaseAuthException) {
      return AuthFailure(error.message ?? 'Sign in again to continue.');
    }
    if (error is FirebaseException) {
      return PersistenceFailure(
        error.message ?? 'Could not load your shell data right now.',
      );
    }
    return const UnknownFailure('Could not load your shell data right now.');
  }
}
