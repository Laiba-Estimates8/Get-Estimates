import '../../domain/entities/fabricator_business_overview.dart';
import '../../domain/entities/fabricator_shell_project.dart';

/// Groups existing submitted bids by their actual submission date. A job bucket
/// means an accepted bid submitted then, not a completion or acceptance date.
class BuildFabricatorBusinessOverviewUseCase {
  const BuildFabricatorBusinessOverviewUseCase();

  FabricatorBusinessOverview call({
    required List<FabricatorShellProject> projects,
    required FabricatorOverviewPeriod period,
    required FabricatorOverviewMetric metric,
    required DateTime now,
  }) {
    final localNow = now.toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    final DateTime start;
    final DateTime end;
    final List<String> labels;
    switch (period) {
      case FabricatorOverviewPeriod.today:
        start = today;
        end = DateTime(today.year, today.month, today.day + 1);
        labels = const ['00', '04', '08', '12', '16', '20'];
      case FabricatorOverviewPeriod.week:
        start = DateTime(
          today.year,
          today.month,
          today.day - today.weekday + 1,
        );
        end = DateTime(start.year, start.month, start.day + 7);
        labels = const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
      case FabricatorOverviewPeriod.month:
        start = DateTime(today.year, today.month);
        end = DateTime(today.year, today.month + 1);
        labels = const ['1–7', '8–14', '15–21', '22–28', '29+'];
      case FabricatorOverviewPeriod.year:
        start = DateTime(today.year);
        end = DateTime(today.year + 1);
        labels = const [
          'J',
          'F',
          'M',
          'A',
          'M',
          'J',
          'J',
          'A',
          'S',
          'O',
          'N',
          'D',
        ];
    }
    final counts = List<int>.filled(labels.length, 0);
    var submitted = 0, active = 0, pending = 0, other = 0, undated = 0;
    for (final project in projects) {
      if (project.isSavedProject) continue;
      final date = project.submittedAt?.toLocal();
      if (date == null) {
        undated++;
        continue;
      }
      if (date.isBefore(start) ||
          !date.isBefore(end) ||
          date.isAfter(localNow)) {
        continue;
      }
      submitted++;
      final status = project.status.trim().toLowerCase();
      final isActive = status.contains('accepted') || status.contains('active');
      if (isActive) {
        active++;
      } else if (status.contains('rejected') || status.contains('close')) {
        other++;
      } else {
        pending++;
      }
      if (metric == FabricatorOverviewMetric.jobs && !isActive) continue;
      final int index;
      switch (period) {
        case FabricatorOverviewPeriod.today:
          index = date.hour ~/ 4;
        case FabricatorOverviewPeriod.week:
          index = date.weekday - 1;
        case FabricatorOverviewPeriod.month:
          index = (date.day - 1) ~/ 7;
        case FabricatorOverviewPeriod.year:
          index = date.month - 1;
      }
      counts[index]++;
    }
    return FabricatorBusinessOverview(
      buckets: List.unmodifiable(
        List.generate(
          labels.length,
          (i) => FabricatorOverviewBucket(labels[i], counts[i]),
        ),
      ),
      submittedBids: submitted,
      activeJobs: active,
      pendingBids: pending,
      otherBids: other,
      undatedBids: undated,
    );
  }
}
