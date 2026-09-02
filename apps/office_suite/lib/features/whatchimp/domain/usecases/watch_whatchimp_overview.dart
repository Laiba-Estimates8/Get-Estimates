import 'package:office_suite/features/whatchimp/domain/entities/whatchimp_workspace.dart';
import 'package:office_suite/features/whatchimp/domain/repositories/whatchimp_repository.dart';

class WatchWhatChimpOverviewUseCase {
  const WatchWhatChimpOverviewUseCase(this.repository);
  final WhatChimpRepository repository;

  Stream<WhatChimpOverview> call() => repository.watchOverview();
}
