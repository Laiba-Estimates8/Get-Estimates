import 'dart:developer' as developer;

import 'package:app/features/estimates/shared/data/datasources/estimate_publish_remote_datasource.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_draft.dart';
import 'package:app/features/estimates/shared/domain/entities/saved_project.dart';
import 'package:app/features/estimates/shared/domain/repositories/estimate_publish_repository.dart';

class EstimatePublishRepositoryImpl implements EstimatePublishRepository {
  EstimatePublishRepositoryImpl(this._remoteDataSource);

  final EstimatePublishRemoteDataSource _remoteDataSource;

  @override
  Future<void> publishSavedProject(SavedProject project) async {
    try {
      await _remoteDataSource.publishSavedProject(project);
    } catch (error, stackTrace) {
      developer.log(
        'Estimate project publish failed',
        name: 'EstimatePublishRepository',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<void> saveEstimate(
    EstimateDraft draft, {
    required double total,
  }) async {
    try {
      await _remoteDataSource.saveEstimate(draft, total: total);
    } catch (error, stackTrace) {
      developer.log(
        'Estimate remote save failed',
        name: 'EstimatePublishRepository',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
