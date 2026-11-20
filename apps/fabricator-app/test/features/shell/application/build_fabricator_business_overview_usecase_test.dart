import 'package:app/features/shell/application/usecases/build_fabricator_business_overview_usecase.dart';
import 'package:app/features/shell/domain/entities/fabricator_business_overview.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_project.dart';
import 'package:flutter_test/flutter_test.dart';

FabricatorShellProject project(
  String id,
  DateTime? date, {
  String status = 'pending',
  bool saved = false,
}) => FabricatorShellProject(
  projectId: id,
  title: id,
  status: status,
  location: '',
  windowsText: '',
  budgetText: '',
  estimatesText: '',
  dateText: '',
  customerBudgetPkr: 0,
  source: saved
      ? FabricatorShellProjectSource.savedProject
      : FabricatorShellProjectSource.submittedBid,
  submittedAt: date,
);

void main() {
  const build = BuildFabricatorBusinessOverviewUseCase();
  final now = DateTime(2026, 11, 20, 16);
  test('week chart excludes saved, undated, future and previous-week bids', () {
    final result = build(
      projects: [
        project('monday', DateTime(2026, 11, 16), status: 'accepted'),
        project('friday', DateTime(2026, 11, 20, 14)),
        project('closed', DateTime(2026, 11, 19), status: 'closed'),
        project('previous', DateTime(2026, 11, 15, 23, 59)),
        project('future', DateTime(2026, 11, 21)),
        project('saved', DateTime(2026, 11, 20), saved: true),
        project('undated', null),
      ],
      period: FabricatorOverviewPeriod.week,
      metric: FabricatorOverviewMetric.bids,
      now: now,
    );
    expect(result.buckets.map((b) => b.count), [1, 0, 0, 1, 1, 0, 0]);
    expect(result.chartTotal, 3);
    expect(result.submittedBids, 3);
    expect(result.activeJobs, 1);
    expect(result.pendingBids, 1);
    expect(result.otherBids, 1);
    expect(result.undatedBids, 1);
  });
  test('jobs chart counts only accepted bids using submission date', () {
    final result = build(
      projects: [
        project('accepted', DateTime(2026, 11, 20), status: 'accepted'),
        project('active', DateTime(2026, 11, 19), status: 'active'),
        project('pending', DateTime(2026, 11, 20)),
        project('rejected', DateTime(2026, 11, 20), status: 'rejected'),
      ],
      period: FabricatorOverviewPeriod.week,
      metric: FabricatorOverviewMetric.jobs,
      now: now,
    );
    expect(result.chartTotal, 2);
    expect(result.submittedBids, 4);
    expect(result.activeJobs, 2);
  });
  test('today uses four-hour buckets and ignores future timestamps', () {
    final result = build(
      projects: [
        project('early', DateTime(2026, 11, 20)),
        project('boundary', DateTime(2026, 11, 20, 4)),
        project('current', DateTime(2026, 11, 20, 16)),
        project('future', DateTime(2026, 11, 20, 17)),
      ],
      period: FabricatorOverviewPeriod.today,
      metric: FabricatorOverviewMetric.bids,
      now: now,
    );
    expect(result.buckets.map((b) => b.count), [1, 1, 0, 0, 1, 0]);
  });
  test('month includes the last days and excludes next month', () {
    final result = build(
      projects: [
        project('start', DateTime(2026, 10, 1)),
        project('end', DateTime(2026, 10, 31, 22)),
        project('next', DateTime(2026, 11, 1)),
      ],
      period: FabricatorOverviewPeriod.month,
      metric: FabricatorOverviewMetric.bids,
      now: DateTime(2026, 10, 31, 23),
    );
    expect(result.buckets.map((b) => b.count), [1, 0, 0, 0, 1]);
  });
  test('year handles boundaries and empty buckets', () {
    final result = build(
      projects: [
        project('old', DateTime(2025, 12, 31)),
        project('january', DateTime(2026)),
        project('november', now),
      ],
      period: FabricatorOverviewPeriod.year,
      metric: FabricatorOverviewMetric.bids,
      now: now,
    );
    expect(result.buckets, hasLength(12));
    expect(result.chartTotal, 2);
    expect(result.buckets.first.count, 1);
    expect(result.buckets[10].count, 1);
    final empty = build(
      projects: [],
      period: FabricatorOverviewPeriod.week,
      metric: FabricatorOverviewMetric.bids,
      now: now,
    );
    expect(empty.chartTotal, 0);
    expect(empty.buckets, hasLength(7));
  });
}
