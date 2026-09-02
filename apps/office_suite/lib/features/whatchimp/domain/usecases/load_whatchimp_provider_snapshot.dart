import 'package:office_suite/features/whatchimp/domain/entities/whatchimp_workspace.dart';
import 'package:office_suite/features/whatchimp/domain/repositories/whatchimp_repository.dart';

class LoadWhatChimpProviderSnapshotUseCase {
  const LoadWhatChimpProviderSnapshotUseCase(this.repository);
  final WhatChimpRepository repository;

  Future<WhatChimpProviderSnapshot> call() => repository.loadProviderSnapshot();
}
